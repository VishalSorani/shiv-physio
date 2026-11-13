-- Add attachments (photos and documents) to treatment plans
-- Each element: {"name","url","storage_path","type":"image"|"document","extension","size_bytes","uploaded_at"}
-- Files themselves live in Firebase Storage under treatment_plans/<patient_id>/...

begin;

alter table public.treatment_plans
  add column if not exists attachments jsonb not null default '[]'::jsonb;

alter table public.treatment_plans
  drop constraint if exists treatment_plans_attachments_is_array;

alter table public.treatment_plans
  add constraint treatment_plans_attachments_is_array
  check (jsonb_typeof(attachments) = 'array');

comment on column public.treatment_plans.attachments is
  'Photos and documents (pdf/ppt/doc) attached to the plan for patient records';

commit;
