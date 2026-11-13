-- Firebase Cloud Messaging device token per user (replaces OneSignal player id).
-- The send-push Edge Function reads it to deliver notifications.

begin;

alter table public.users
  add column if not exists fcm_token text,
  add column if not exists fcm_token_updated_at timestamptz;

-- One device token belongs to one account: when a phone logs into another
-- account the app clears it from the old one using this index.
create index if not exists users_fcm_token_idx
  on public.users (fcm_token)
  where fcm_token is not null;

comment on column public.users.fcm_token is
  'Firebase Cloud Messaging registration token of the user''s Android device';

commit;
