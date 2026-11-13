# Push notifications (Firebase Cloud Messaging)

Android only for now. OneSignal has been removed.

## How it works

| Piece | Where |
|---|---|
| Receive / display (foreground, background, app closed), tap handling | `lib/data/service/push_notification_service.dart`, wired in `lib/main.dart` |
| Device token | `public.users.fcm_token`, saved on login and on token refresh, cleared on logout |
| Sending | App → Supabase Edge Function `send-push` → FCM HTTP v1 |
| In-app notification list | `public.notifications` (row written by `send-push`) |

- **App open:** the FCM message is shown as a heads-up notification by `flutter_local_notifications` and open screens refresh.
- **Background / closed:** Android shows the notification itself on the `shiv_physio_high_importance` channel (high priority).
- **Tap:** doctor → Appointments tab (appointment notifications) or Notifications; patient → My Bills (`bill_created`) or Notifications.
- `send-push` verifies the caller's **Firebase ID token**. The doctor may notify anyone; a patient may notify only the doctor or themselves.

## One-time setup

1. **Database:** run `supabase/migrations/202611130004_add_fcm_token_to_users.sql` in the Supabase SQL editor.

2. **Service account key:** Firebase Console → Project settings → Service accounts → *Generate new private key*. Keep the JSON file private (never commit it).

3. **Edge Function secret and deploy** (Supabase CLI, from the project root):

   ```bash
   supabase login
   supabase link --project-ref ygzzqzuajrgpvrjcmqmf
   supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat /path/to/service-account.json)"
   supabase functions deploy send-push --no-verify-jwt
   ```

   `--no-verify-jwt` is required: callers authenticate with their Firebase ID token, which the function verifies itself.

4. **Firebase Cloud Messaging API (V1)** must be enabled: Firebase Console → Project settings → Cloud Messaging.

5. Rebuild the app (`flutter clean && flutter run`). On Android 13+ the app asks for notification permission on first launch.

## Testing

1. Log in on a phone. `users.fcm_token` for that user should be filled.
2. From another account, trigger a notification (book/approve/cancel an appointment, or save a bill), or call the function directly:

   ```bash
   curl -X POST "https://ygzzqzuajrgpvrjcmqmf.supabase.co/functions/v1/send-push" \
     -H "Authorization: Bearer <FIREBASE_ID_TOKEN>" \
     -H "Content-Type: application/json" \
     -d '{"user_id":"<TARGET_USER_ID>","title":"Test","body":"Hello","type":"general"}'
   ```

   Response `{"saved":true,"pushed":true}` means FCM accepted it. `pushed:false, reason:"no_device"` means the target has no token yet.
3. Check all three states: app open, app in background, app swiped away.
4. Logs: Supabase Dashboard → Edge Functions → send-push → Logs.

## Notes

- Some phones (Xiaomi/MIUI, Oppo/ColorOS, Vivo, OnePlus) block notifications for apps that were swiped away until **Autostart** is allowed and battery optimisation is turned off for the app. This is a phone setting, not something the app can change.
- iOS: not configured yet (needs an APNs key in Firebase, Push Notifications capability and Background Modes in Xcode). `PushNotificationService` does nothing on iOS.
