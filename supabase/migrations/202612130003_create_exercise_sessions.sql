-- Camera-coached exercise sessions: what the patient did each time they
-- exercised with the phone camera, so the doctor can follow their progress.
-- Only numbers are stored; no picture or video leaves the phone.

begin;

create table if not exists public.exercise_sessions (
  id uuid primary key default gen_random_uuid(),
  assignment_id uuid references public.exercise_assignments(id) on delete cascade,
  patient_id text not null references public.users(id) on delete cascade,
  -- Coached exercise, e.g. 'shoulder_abduction'
  exercise text not null,
  side text not null check (side in ('left', 'right')),
  sets_planned int not null check (sets_planned between 1 and 20),
  reps_planned int not null check (reps_planned between 1 and 100),
  hold_seconds int not null default 0 check (hold_seconds between 0 and 600),
  sets_done int not null default 0 check (sets_done >= 0),
  reps_done int not null default 0 check (reps_done >= 0),
  good_reps int not null default 0 check (good_reps >= 0),
  -- All sets finished, or stopped early
  finished boolean not null default false,
  -- Range of motion in degrees, as the camera measured it
  best_rom numeric(5, 1),
  avg_rom numeric(5, 1),
  pain int check (pain between 0 and 10),
  duration_seconds int not null default 0 check (duration_seconds >= 0),
  -- One entry per counted rep: {set, rom, good, fast, issues[], seconds}
  reps jsonb not null default '[]'::jsonb,
  -- How often each correction came up: {"Keep your knee straight": 3}
  corrections jsonb not null default '{}'::jsonb,
  started_at timestamptz not null,
  created_at timestamptz not null default now()
);

create index if not exists exercise_sessions_patient_idx
  on public.exercise_sessions (patient_id, started_at desc);
create index if not exists exercise_sessions_assignment_idx
  on public.exercise_sessions (assignment_id, started_at desc);

-- Same access model as the other exercise tables for now (Plan B1).
alter table public.exercise_sessions disable row level security;
grant select, insert, update, delete on public.exercise_sessions to anon, authenticated;

commit;
