# Supabase (Database)

This folder contains SQL migrations for the Shiv Physio App (physiotherapy clinic).

## Apply migrations

You can apply [`supabase/migrations/202512270001_init.sql`](migrations/202512270001_init.sql) using either:

- Supabase Dashboard → **SQL Editor** (run the file contents), or
- Supabase CLI: `supabase db push` (if you have a local Supabase project initialized)

## What the migration includes

- `users` linked to `auth.users` (Google sign-in)
- Doctors marked by `users.is_doctor`, one main doctor by `users.is_main_doctor`
- `appointments` with pending approval flow + no overlap constraint
- Doctor-managed availability windows + time off
- Slot generation function `public.get_available_slots(...)`
- Appointment slot validation trigger (ensures bookings match an available slot)
- RLS policies for all tables
- Optional Supabase Storage bucket + policies for videos (`videos` bucket)

## Doctors

The clinic can have more than one doctor account (migration
`202612130002_allow_multiple_doctors.sql`). They all work on the same clinic:
bookings, timings, patients and posts belong to the **main doctor**
(`users.is_main_doctor`, returned by `public.get_doctor_id()`).

Make an account a doctor (SQL editor; the person signs out and in again):

```sql
update public.users set is_doctor = true where email = 'someone@gmail.com';
```

Also add their Firebase UID to `isDoctor()` in `storage.rules` and publish it,
so they can upload files. Chats and push notifications still go to the main
doctor only.
