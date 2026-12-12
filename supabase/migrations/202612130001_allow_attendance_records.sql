-- Attendance: the doctor can record a visit that already happened (came or
-- did not come) at any time of any past day, also outside the bookable slots.
-- Bookings (pending / confirmed) are still checked against the free slots.
create or replace function public.validate_appointment_slot()
 returns trigger
 language plpgsql
as $function$
declare
  v_slot_minutes int;
  v_tz text;
  v_start_local timestamp;
  v_end_local timestamp;
  v_expected_end timestamptz;
  v_doctor_id text;
  v_exists boolean;
begin
  v_slot_minutes := public.get_slot_minutes();
  v_tz := public.get_clinic_timezone();
  v_doctor_id := public.get_doctor_id();

  if v_doctor_id is null then
    raise exception 'Doctor profile not configured yet';
  end if;
  if new.doctor_id <> v_doctor_id then
    raise exception 'Invalid doctor_id';
  end if;

  -- Attendance record of a visit that has already started
  if new.status in ('completed', 'no_show') then
    if new.start_at > now() + interval '15 minutes' then
      raise exception 'A visit can only be marked once it has started';
    end if;
    return new;
  end if;

  v_expected_end := new.start_at + (v_slot_minutes || ' minutes')::interval;
  if new.end_at <> v_expected_end then
    raise exception 'Appointment must be exactly % minutes', v_slot_minutes;
  end if;

  v_start_local := (new.start_at at time zone v_tz);
  v_end_local := (new.end_at at time zone v_tz);
  if extract(second from v_start_local) <> 0 or extract(second from v_end_local) <> 0 then
    raise exception 'Appointment must be aligned to minute boundary';
  end if;
  if (extract(minute from v_start_local)::int % v_slot_minutes) <> 0 then
    raise exception 'Appointment start must align to % minute slots', v_slot_minutes;
  end if;

  select exists (
    select 1
    from public.get_available_slots(null, new.doctor_id) s
    where s.slot_start_at = new.start_at
      and s.slot_end_at = new.end_at
  ) into v_exists;

  if not v_exists then
    raise exception 'Selected slot is not available';
  end if;

  return new;
end;
$function$;
