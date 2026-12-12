-- Home exercises: what the doctor assigned, and which days the patient did them.

begin;

create table if not exists public.exercise_assignments (
  id uuid primary key default gen_random_uuid(),
  patient_id text not null references public.users(id) on delete cascade,
  doctor_id text not null references public.users(id) on delete restrict,
  name text not null,
  sets int not null default 3 check (sets between 1 and 20),
  reps int not null default 10 check (reps between 1 and 100),
  hold_seconds int not null default 0 check (hold_seconds between 0 and 600),
  per_day int not null default 1 check (per_day between 1 and 10),
  instructions text,
  note text,
  -- Optional demo video/photo from the clinic's content
  content_id uuid references public.content(id) on delete set null,
  start_date date not null default current_date,
  end_date date,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint exercise_assignments_dates_chk
    check (end_date is null or end_date >= start_date)
);

create index if not exists exercise_assignments_patient_idx
  on public.exercise_assignments (patient_id, is_active);

drop trigger if exists exercise_assignments_set_updated_at on public.exercise_assignments;
create trigger exercise_assignments_set_updated_at
before update on public.exercise_assignments
for each row execute function public.set_updated_at();

-- One row per exercise per day it was completed
create table if not exists public.exercise_logs (
  id uuid primary key default gen_random_uuid(),
  assignment_id uuid not null references public.exercise_assignments(id) on delete cascade,
  patient_id text not null references public.users(id) on delete cascade,
  log_date date not null,
  pain int check (pain between 0 and 10),
  created_at timestamptz not null default now(),
  unique (assignment_id, log_date)
);

create index if not exists exercise_logs_patient_date_idx
  on public.exercise_logs (patient_id, log_date desc);

-- Same access model as the rest of the schema for now (Plan B1).
alter table public.exercise_assignments disable row level security;
alter table public.exercise_logs disable row level security;
grant select, insert, update, delete on public.exercise_assignments to anon, authenticated;
grant select, insert, update, delete on public.exercise_logs to anon, authenticated;

commit;
