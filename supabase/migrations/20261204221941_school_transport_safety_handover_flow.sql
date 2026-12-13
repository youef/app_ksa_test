alter table public.carpool_participants
  add column if not exists pickup_code_hash text,
  add column if not exists pickup_code_expires_at timestamptz,
  add column if not exists pickup_code_attempts integer not null default 0,
  add column if not exists boarded_at timestamptz,
  add column if not exists handover_code_hash text,
  add column if not exists handover_code_expires_at timestamptz,
  add column if not exists handover_code_attempts integer not null default 0,
  add column if not exists handed_over_at timestamptz,
  add column if not exists pickup_delay_notified_at timestamptz,
  add column if not exists handover_delay_notified_at timestamptz;

create table if not exists public.carpool_safety_events (
  id uuid primary key default gen_random_uuid(),
  participant_id uuid not null references public.carpool_participants(id) on delete cascade,
  request_id uuid not null references public.requests(id) on delete cascade,
  actor_id uuid not null references public.profiles(id) on delete restrict,
  event_type text not null check (event_type in (
    'pickup_code_issued','student_boarded','handover_code_issued','student_handed_over',
    'pickup_delay_alerted','handover_delay_alerted'
  )),
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists carpool_safety_events_participant_created_idx
  on public.carpool_safety_events(participant_id, created_at desc);
alter table public.carpool_safety_events enable row level security;
drop policy if exists carpool_safety_events_visible_to_trip_parties on public.carpool_safety_events;
create policy carpool_safety_events_visible_to_trip_parties
on public.carpool_safety_events for select to authenticated
using (
  exists (
    select 1 from public.carpool_participants cp
    join public.requests r on r.id = cp.carpool_request_id
    where cp.id = carpool_safety_events.participant_id
      and (cp.user_id = (select auth.uid()) or r.requester_id = (select auth.uid()))
  )
);
revoke all on public.carpool_safety_events from anon, authenticated;
grant select on public.carpool_safety_events to authenticated;

create or replace function public.carpool_issue_safety_code(p_participant_id uuid, p_code_kind text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid;
  v_requester_id uuid;
  v_status text;
  v_code text;
  v_actor uuid := auth.uid();
begin
  if v_actor is null then raise exception 'AUTH_REQUIRED'; end if;
  if p_code_kind not in ('pickup','handover') then raise exception 'INVALID_CODE_KIND'; end if;

  select cp.user_id, r.requester_id, cp.status
    into v_user_id, v_requester_id, v_status
  from public.carpool_participants cp
  join public.requests r on r.id = cp.carpool_request_id
  where cp.id = p_participant_id
  for update of cp;

  if not found then raise exception 'PARTICIPANT_NOT_FOUND'; end if;
  if p_code_kind = 'pickup' then
    if v_actor <> v_user_id or v_status <> 'confirmed' then raise exception 'NOT_ALLOWED_TO_ISSUE_PICKUP_CODE'; end if;
  else
    if v_actor <> v_requester_id or v_status <> 'onboard' then raise exception 'NOT_ALLOWED_TO_ISSUE_HANDOVER_CODE'; end if;
  end if;

  v_code := upper(substr(encode(extensions.gen_random_bytes(8), 'hex'), 1, 8));

  if p_code_kind = 'pickup' then
    update public.carpool_participants
      set pickup_code_hash = encode(extensions.digest(v_code, 'sha256'), 'hex'),
          pickup_code_expires_at = now() + interval '15 minutes',
          pickup_code_attempts = 0
    where id = p_participant_id;
    insert into public.carpool_safety_events(participant_id, request_id, actor_id, event_type)
      select p_participant_id, cp.carpool_request_id, v_actor, 'pickup_code_issued'
      from public.carpool_participants cp where cp.id = p_participant_id;
    insert into public.notifications(user_id, type, title, body, data, target_type, target_id)
      select v_requester_id, 'school_transport_safety', 'رمز صعود جاهز', 'ولي الأمر أنشأ رمز التحقق لصعود الطالب.', jsonb_build_object('participant_id',p_participant_id,'kind','pickup'), 'request', cp.carpool_request_id
      from public.carpool_participants cp where cp.id = p_participant_id;
  else
    update public.carpool_participants
      set handover_code_hash = encode(extensions.digest(v_code, 'sha256'), 'hex'),
          handover_code_expires_at = now() + interval '15 minutes',
          handover_code_attempts = 0
    where id = p_participant_id;
    insert into public.carpool_safety_events(participant_id, request_id, actor_id, event_type)
      select p_participant_id, cp.carpool_request_id, v_actor, 'handover_code_issued'
      from public.carpool_participants cp where cp.id = p_participant_id;
    insert into public.notifications(user_id, type, title, body, data, target_type, target_id)
      select v_user_id, 'school_transport_safety', 'رمز التسليم جاهز', 'مقدم التوصيل أنشأ رمز تأكيد تسليم الطالب لولي الأمر.', jsonb_build_object('participant_id',p_participant_id,'kind','handover'), 'request', cp.carpool_request_id
      from public.carpool_participants cp where cp.id = p_participant_id;
  end if;

  return v_code;
end;
$$;

create or replace function public.carpool_verify_safety_code(p_participant_id uuid, p_code_kind text, p_code text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid;
  v_requester_id uuid;
  v_request_id uuid;
  v_status text;
  v_hash text;
  v_expires timestamptz;
  v_attempts integer;
  v_actor uuid := auth.uid();
begin
  if v_actor is null then raise exception 'AUTH_REQUIRED'; end if;
  if p_code_kind not in ('pickup','handover') then raise exception 'INVALID_CODE_KIND'; end if;

  select cp.user_id, r.requester_id, cp.carpool_request_id, cp.status,
         case when p_code_kind = 'pickup' then cp.pickup_code_hash else cp.handover_code_hash end,
         case when p_code_kind = 'pickup' then cp.pickup_code_expires_at else cp.handover_code_expires_at end,
         case when p_code_kind = 'pickup' then cp.pickup_code_attempts else cp.handover_code_attempts end
    into v_user_id, v_requester_id, v_request_id, v_status, v_hash, v_expires, v_attempts
  from public.carpool_participants cp
  join public.requests r on r.id = cp.carpool_request_id
  where cp.id = p_participant_id
  for update of cp;

  if not found then raise exception 'PARTICIPANT_NOT_FOUND'; end if;
  if p_code_kind = 'pickup' then
    if v_actor <> v_requester_id or v_status <> 'confirmed' then raise exception 'NOT_ALLOWED_TO_VERIFY_PICKUP'; end if;
  else
    if v_actor <> v_user_id or v_status <> 'onboard' then raise exception 'NOT_ALLOWED_TO_VERIFY_HANDOVER'; end if;
  end if;

  if v_hash is null or v_expires is null or v_expires <= now() or v_attempts >= 5
     or encode(extensions.digest(upper(trim(coalesce(p_code,''))), 'sha256'), 'hex') <> v_hash then
    if p_code_kind = 'pickup' then
      update public.carpool_participants
        set pickup_code_attempts = least(pickup_code_attempts + 1, 5),
            pickup_code_hash = case when pickup_code_attempts + 1 >= 5 or pickup_code_expires_at <= now() then null else pickup_code_hash end
      where id = p_participant_id;
    else
      update public.carpool_participants
        set handover_code_attempts = least(handover_code_attempts + 1, 5),
            handover_code_hash = case when handover_code_attempts + 1 >= 5 or handover_code_expires_at <= now() then null else handover_code_hash end
      where id = p_participant_id;
    end if;
    return false;
  end if;

  if p_code_kind = 'pickup' then
    update public.carpool_participants
      set status = 'onboard', boarded_at = now(), pickup_code_hash = null,
          pickup_code_expires_at = null, pickup_code_attempts = 0
    where id = p_participant_id;
    insert into public.carpool_safety_events(participant_id, request_id, actor_id, event_type)
      values (p_participant_id, v_request_id, v_actor, 'student_boarded');
    insert into public.notifications(user_id, type, title, body, data, target_type, target_id)
      values (v_user_id, 'school_transport_safety', 'تم تأكيد صعود الطالب', 'تم التحقق من رمز الصعود وتسجيل صعود الطالب.', jsonb_build_object('participant_id',p_participant_id), 'request', v_request_id);
  else
    update public.carpool_participants
      set status = 'completed', handed_over_at = now(), handover_code_hash = null,
          handover_code_expires_at = null, handover_code_attempts = 0
    where id = p_participant_id;
    insert into public.carpool_safety_events(participant_id, request_id, actor_id, event_type)
      values (p_participant_id, v_request_id, v_actor, 'student_handed_over');
    insert into public.notifications(user_id, type, title, body, data, target_type, target_id)
      values (v_requester_id, 'school_transport_safety', 'تم تأكيد تسليم الطالب', 'تم التحقق من رمز التسليم وتسجيل استلام الطالب.', jsonb_build_object('participant_id',p_participant_id), 'request', v_request_id);
  end if;
  return true;
end;
$$;

revoke all on function public.carpool_issue_safety_code(uuid,text) from public, anon;
revoke all on function public.carpool_verify_safety_code(uuid,text,text) from public, anon;
grant execute on function public.carpool_issue_safety_code(uuid,text) to authenticated;
grant execute on function public.carpool_verify_safety_code(uuid,text,text) to authenticated;

create or replace function public.hayna_school_transport_delay_alerts()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer := 0;
  rec record;
begin
  for rec in
    update public.carpool_participants cp
       set pickup_delay_notified_at = now()
      from public.requests r
     where r.id = cp.carpool_request_id
       and cp.status = 'confirmed'
       and r.departure_time is not null
       and r.departure_time < now() - interval '15 minutes'
       and cp.pickup_delay_notified_at is null
    returning cp.id, cp.user_id, cp.carpool_request_id, r.requester_id
  loop
    insert into public.notifications(user_id,type,title,body,data,target_type,target_id)
    values
      (rec.user_id,'school_transport_delay','تأخر تأكيد صعود الطالب','موعد الانطلاق مضى ولم يتم تأكيد صعود الطالب بعد.',jsonb_build_object('participant_id',rec.id),'request',rec.carpool_request_id),
      (rec.requester_id,'school_transport_delay','تأخر تأكيد الصعود','لم يتم تأكيد صعود أحد الركاب بعد موعد الانطلاق.',jsonb_build_object('participant_id',rec.id),'request',rec.carpool_request_id);
    insert into public.carpool_safety_events(participant_id,request_id,actor_id,event_type)
      values (rec.id,rec.carpool_request_id,rec.requester_id,'pickup_delay_alerted');
    v_count := v_count + 1;
  end loop;

  for rec in
    update public.carpool_participants cp
       set handover_delay_notified_at = now()
      from public.requests r
     where r.id = cp.carpool_request_id
       and cp.status = 'onboard'
       and cp.boarded_at is not null
       and cp.boarded_at < now() - interval '60 minutes'
       and cp.handover_delay_notified_at is null
    returning cp.id, cp.user_id, cp.carpool_request_id, r.requester_id
  loop
    insert into public.notifications(user_id,type,title,body,data,target_type,target_id)
    values
      (rec.user_id,'school_transport_delay','تذكير بتأكيد التسليم','لم يُسجل تأكيد تسليم الطالب بعد مرور الوقت المحدد للتنبيه.',jsonb_build_object('participant_id',rec.id),'request',rec.carpool_request_id),
      (rec.requester_id,'school_transport_delay','يرجى متابعة تسليم الطالب','لم يتم تسجيل تأكيد تسليم الطالب بعد مرور 60 دقيقة من الصعود.',jsonb_build_object('participant_id',rec.id),'request',rec.carpool_request_id);
    insert into public.carpool_safety_events(participant_id,request_id,actor_id,event_type)
      values (rec.id,rec.carpool_request_id,rec.requester_id,'handover_delay_alerted');
    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

revoke all on function public.hayna_school_transport_delay_alerts() from public, anon, authenticated;
do $$
declare v_job_id bigint;
begin
  select jobid into v_job_id from cron.job where jobname = 'hayna-school-transport-delay-alerts';
  if v_job_id is not null then perform cron.unschedule(v_job_id); end if;
  perform cron.schedule('hayna-school-transport-delay-alerts','*/5 * * * *',
    'select public.hayna_school_transport_delay_alerts();');
end $$;