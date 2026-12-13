-- More than one doctor account for the clinic.
--
-- The clinic still has one schedule: bookings, timings, time off, patients and
-- posts belong to the main doctor (get_doctor_id()). Every account with
-- is_doctor = true can sign in to the doctor app and works on that clinic.
-- The doctor who exists now becomes the main doctor.

-- 1) Mark the main doctor, before more doctors can exist
alter table public.users
  add column if not exists is_main_doctor boolean not null default false;

update public.users
set is_main_doctor = true
where id = (
  select u.id from public.users u
  where u.is_doctor = true
  order by u.created_at, u.id
  limit 1
)
and not exists (select 1 from public.users where is_main_doctor = true);

create unique index if not exists users_single_main_doctor_unique
  on public.users ((is_main_doctor))
  where is_main_doctor = true;

-- The main doctor is always a doctor
alter table public.users drop constraint if exists users_main_doctor_is_doctor_chk;
alter table public.users
  add constraint users_main_doctor_is_doctor_chk
  check (not is_main_doctor or is_doctor);

-- 2) Allow more than one doctor
drop index if exists public.users_single_doctor_unique;

-- 3) The clinic's doctor is the main doctor (any doctor if none is marked)
create or replace function public.get_doctor_id()
returns text
language sql
stable
as $$
  select u.id
  from public.users u
  where u.is_doctor = true
  order by u.is_main_doctor desc, u.created_at, u.id
  limit 1;
$$;

grant execute on function public.get_doctor_id() to anon, authenticated;

-- 4) Clients cannot make themselves a doctor or the main doctor
create or replace function public.prevent_is_doctor_change()
returns trigger
language plpgsql
as $$
begin
  if (new.is_doctor is distinct from old.is_doctor
      or new.is_main_doctor is distinct from old.is_main_doctor)
     and current_user not in ('postgres', 'service_role', 'supabase_admin') then
    raise exception 'is_doctor cannot be changed from client';
  end if;
  return new;
end;
$$;

drop trigger if exists users_prevent_is_doctor_change on public.users;
create trigger users_prevent_is_doctor_change
before update of is_doctor, is_main_doctor on public.users
for each row execute function public.prevent_is_doctor_change();

-- A new row cannot start as a doctor either
create or replace function public.prevent_is_doctor_insert()
returns trigger
language plpgsql
as $$
begin
  if (new.is_doctor or new.is_main_doctor)
     and current_user not in ('postgres', 'service_role', 'supabase_admin') then
    raise exception 'is_doctor cannot be set from client';
  end if;
  return new;
end;
$$;

drop trigger if exists users_prevent_is_doctor_insert on public.users;
create trigger users_prevent_is_doctor_insert
before insert on public.users
for each row execute function public.prevent_is_doctor_insert();

-- -----------------------------------------------------------------------------
-- Make another account a doctor (SQL editor). They sign out and in again.
--
--   update public.users set is_doctor = true where email = 'someone@gmail.com';
--
-- Make a different doctor the main one (patients then book with them):
--
--   update public.users set is_main_doctor = false where is_main_doctor;
--   update public.users set is_main_doctor = true  where email = 'doctor@gmail.com';
-- -----------------------------------------------------------------------------
