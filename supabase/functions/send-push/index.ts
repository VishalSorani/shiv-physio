// Supabase Edge Function: send-push
//
// Saves an in-app notification and delivers it as a Firebase Cloud Messaging
// (FCM HTTP v1) push to the target user's Android device.
//
// Request (POST, JSON):
//   Authorization: Bearer <Firebase ID token of the signed-in app user>
//   { "user_id": "...", "title": "...", "body": "...",
//     "type": "appointment_booked", "related_id": "...", "data": { ... } }
//
// Secrets (supabase secrets set ...):
//   FIREBASE_SERVICE_ACCOUNT  JSON of a Firebase service account key
//   (SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided automatically)
//
// Deploy:  supabase functions deploy send-push --no-verify-jwt
// (the gateway JWT check is off because callers authenticate with Firebase;
//  this function verifies the Firebase ID token itself).

import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import {
  createRemoteJWKSet,
  importPKCS8,
  jwtVerify,
  SignJWT,
} from "npm:jose@5.9.6";

const CHANNEL_ID = "shiv_physio_high_importance";

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

const serviceAccount: ServiceAccount = JSON.parse(
  Deno.env.get("FIREBASE_SERVICE_ACCOUNT") ?? "{}",
);
const projectId = serviceAccount.project_id;

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

// Google's public keys for Firebase Auth ID tokens
const firebaseJwks = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);

function json(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

async function verifyCaller(req: Request): Promise<string | null> {
  const header = req.headers.get("Authorization") ?? "";
  const token = header.startsWith("Bearer ") ? header.slice(7) : "";
  if (!token) return null;
  try {
    const { payload } = await jwtVerify(token, firebaseJwks, {
      issuer: `https://securetoken.google.com/${projectId}`,
      audience: projectId,
    });
    return typeof payload.sub === "string" ? payload.sub : null;
  } catch (_) {
    return null;
  }
}

// OAuth2 access token for FCM, cached until shortly before it expires
let cachedAccessToken: { token: string; expiresAt: number } | null = null;

async function getAccessToken(): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cachedAccessToken && cachedAccessToken.expiresAt - 60 > now) {
    return cachedAccessToken.token;
  }
  const key = await importPKCS8(serviceAccount.private_key, "RS256");
  const assertion = await new SignJWT({
    scope: "https://www.googleapis.com/auth/firebase.messaging",
  })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(serviceAccount.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt(now)
    .setExpirationTime(now + 3600)
    .sign(key);

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!res.ok) {
    throw new Error(`OAuth token request failed: ${res.status} ${await res.text()}`);
  }
  const data = await res.json();
  cachedAccessToken = {
    token: data.access_token,
    expiresAt: now + (data.expires_in ?? 3600),
  };
  return cachedAccessToken.token;
}

async function sendFcm(
  fcmToken: string,
  title: string,
  body: string,
  data: Record<string, string>,
): Promise<{ ok: boolean; invalidToken: boolean; error?: string }> {
  const accessToken = await getAccessToken();
  const res = await fetch(
    `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token: fcmToken,
          notification: { title, body },
          data,
          android: {
            priority: "HIGH",
            ttl: "86400s",
            notification: {
              channel_id: CHANNEL_ID,
              icon: "ic_stat_notification",
              color: "#1B4F72",
              sound: "default",
              default_vibrate_timings: true,
              notification_priority: "PRIORITY_HIGH",
              visibility: "PRIVATE",
            },
          },
        },
      }),
    },
  );
  if (res.ok) return { ok: true, invalidToken: false };

  const text = await res.text();
  // Token no longer valid (app uninstalled, data cleared, token rotated)
  // Only FCM's explicit "token is dead" answers; other errors (e.g. API not
  // enabled, wrong project) must not wipe valid tokens.
  const invalidToken = text.includes("UNREGISTERED") ||
    (res.status === 400 && text.includes("registration token"));
  return { ok: false, invalidToken, error: `${res.status} ${text}` };
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "Method not allowed" });
  if (!projectId || !serviceAccount.private_key) {
    return json(500, { error: "FIREBASE_SERVICE_ACCOUNT secret is not set" });
  }

  const callerId = await verifyCaller(req);
  if (!callerId) return json(401, { error: "Invalid or missing Firebase ID token" });

  let payload: {
    user_id?: string;
    title?: string;
    body?: string;
    type?: string;
    related_id?: string | null;
    data?: Record<string, unknown> | null;
  };
  try {
    payload = await req.json();
  } catch (_) {
    return json(400, { error: "Body must be JSON" });
  }

  const userId = (payload.user_id ?? "").trim();
  const title = (payload.title ?? "").trim().slice(0, 200);
  const body = (payload.body ?? "").trim().slice(0, 1000);
  const type = (payload.type ?? "general").trim().slice(0, 64);
  if (!userId || !title || !body) {
    return json(400, { error: "user_id, title and body are required" });
  }

  // Load caller and target
  const { data: users, error: usersError } = await supabase
    .from("users")
    .select("id, is_doctor, fcm_token")
    .in("id", [callerId, userId]);
  if (usersError) return json(500, { error: usersError.message });

  const caller = users?.find((u) => u.id === callerId);
  const target = users?.find((u) => u.id === userId);
  if (!caller) return json(403, { error: "Caller is not a registered user" });
  if (!target) return json(404, { error: "Target user not found" });

  // The doctor may notify anyone; a patient only themselves or the doctor.
  if (!caller.is_doctor && !target.is_doctor && target.id !== caller.id) {
    return json(403, { error: "Not allowed to notify this user" });
  }

  const extraData = payload.data ?? {};

  // 1) In-app notification (always saved, even without a device token)
  const { data: saved, error: saveError } = await supabase
    .from("notifications")
    .insert({
      user_id: userId,
      title,
      message: body,
      notification_type: type,
      related_id: payload.related_id ?? null,
      data: extraData,
      sent_at: new Date().toISOString(),
    })
    .select("id")
    .single();
  if (saveError) console.error("Saving notification failed:", saveError.message);

  // 2) Push to the device
  if (!target.fcm_token) {
    return json(200, { saved: !saveError, pushed: false, reason: "no_device" });
  }

  const data: Record<string, string> = { type };
  for (const [k, v] of Object.entries(extraData)) {
    if (v !== null && v !== undefined) {
      data[k] = typeof v === "string" ? v : JSON.stringify(v);
    }
  }
  if (payload.related_id) data.related_id = String(payload.related_id);
  if (saved?.id) data.notification_id = String(saved.id);

  try {
    const result = await sendFcm(target.fcm_token, title, body, data);
    if (!result.ok) {
      console.error("FCM send failed:", result.error);
      if (result.invalidToken) {
        await supabase
          .from("users")
          .update({ fcm_token: null, fcm_token_updated_at: new Date().toISOString() })
          .eq("id", userId)
          .eq("fcm_token", target.fcm_token);
      }
      return json(200, { saved: !saveError, pushed: false, reason: "fcm_error" });
    }
    return json(200, { saved: !saveError, pushed: true });
  } catch (e) {
    console.error("FCM send error:", e);
    return json(200, { saved: !saveError, pushed: false, reason: "fcm_error" });
  }
});
