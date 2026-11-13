-- Delete a patient and everything linked to them, in one transaction.
--
-- appointments.patient_id is ON DELETE RESTRICT, so appointments must be removed
-- first. treatment_plans and notifications are ON DELETE CASCADE and go with the
-- user row. Files in Firebase Storage are removed by the app.

begin;

create or replace function public.delete_patient(p_patient_id text)
returns void
language plpgsql
as $$
begin
  if not exists (select 1 from public.users where id = p_patient_id) then
    raise exception 'Patient not found';
  end if;

  if exists (select 1 from public.users where id = p_patient_id and is_doctor) then
    raise exception 'The doctor account cannot be deleted';
  end if;

  -- Appointments the patient cancelled on other bookings keep their history
  update public.appointments set cancelled_by = null where cancelled_by = p_patient_id;

  delete from public.appointments where patient_id = p_patient_id;

  -- Cascades to treatment_plans and notifications
  delete from public.users where id = p_patient_id;
end;
$$;

grant execute on function public.delete_patient(text) to anon, authenticated;

commit;
