create or replace function public.carpool_safety_audit_trigger()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := auth.uid();
  v_requester uuid;
begin
  select requester_id into v_requester from public.requests where id = new.carpool_request_id;

  if new.pickup_code_hash is distinct from old.pickup_code_hash and new.pickup_code_hash is not null then
    insert into public.carpool_safety_events(participant_id,request_id,actor_id,event_type)
      values (new.id,new.carpool_request_id,coalesce(v_actor,new.user_id),'pickup_code_issued');
    insert into public.notifications(user_id,type,title,body,data,target_type,target_id)
      values (v_requester,'school_transport_safety','رمز صعود جاهز','ولي الأمر أنشأ رمز التحقق لصعود الطالب.',jsonb_build_object('participant_id',new.id,'kind','pickup'),'request',new.carpool_request_id);
  end if;

  if new.status is distinct from old.status and new.status = 'onboard' then
    insert into public.carpool_safety_events(participant_id,request_id,actor_id,event_type)
      values (new.id,new.carpool_request_id,coalesce(v_actor,v_requester),'student_boarded');
  end if;

  if new.handover_code_hash is distinct from old.handover_code_hash and new.handover_code_hash is not null then
    insert into public.carpool_safety_events(participant_id,request_id,actor_id,event_type)
      values (new.id,new.carpool_request_id,coalesce(v_actor,v_requester),'handover_code_issued');
    insert into public.notifications(user_id,type,title,body,data,target_type,target_id)
      values (new.user_id,'school_transport_safety','رمز التسليم جاهز','مقدم التوصيل أنشأ رمز تأكيد تسليم الطالب لولي الأمر.',jsonb_build_object('participant_id',new.id,'kind','handover'),'request',new.carpool_request_id);
  end if;

  if new.status is distinct from old.status and new.status = 'completed' then
    insert into public.carpool_safety_events(participant_id,request_id,actor_id,event_type)
      values (new.id,new.carpool_request_id,coalesce(v_actor,new.user_id),'student_handed_over');
  end if;
  return new;
end;
$$;
revoke all on function public.carpool_safety_audit_trigger() from public, anon, authenticated;
drop trigger if exists trg_carpool_safety_audit on public.carpool_participants;
create trigger trg_carpool_safety_audit
after update of pickup_code_hash, handover_code_hash, status
on public.carpool_participants
for each row execute function public.carpool_safety_audit_trigger();

create or replace function public.carpool_issue_safety_code(p_participant_id uuid, p_code_kind text)
returns text
language plpgsql
security invoker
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
  if p_code_kind is null or p_code_kind not in ('pickup','handover') then raise exception 'INVALID_CODE_KIND'; end if;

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
  else
    update public.carpool_participants
      set handover_code_hash = encode(extensions.digest(v_code, 'sha256'), 'hex'),
          handover_code_expires_at = now() + interval '15 minutes',
          handover_code_attempts = 0
    where id = p_participant_id;
  end if;
  return v_code;
end;
$$;

create or replace function public.carpool_verify_safety_code(p_participant_id uuid, p_code_kind text, p_code text)
returns boolean
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_user_id uuid;
  v_requester_id uuid;
  v_status text;
  v_hash text;
  v_expires timestamptz;
  v_attempts integer;
  v_actor uuid := auth.uid();
begin
  if v_actor is null then raise exception 'AUTH_REQUIRED'; end if;
  if p_code_kind is null or p_code_kind not in ('pickup','handover') then raise exception 'INVALID_CODE_KIND'; end if;

  select cp.user_id, r.requester_id, cp.status,
         case when p_code_kind = 'pickup' then cp.pickup_code_hash else cp.handover_code_hash end,
         case when p_code_kind = 'pickup' then cp.pickup_code_expires_at else cp.handover_code_expires_at end,
         case when p_code_kind = 'pickup' then cp.pickup_code_attempts else cp.handover_code_attempts end
    into v_user_id, v_requester_id, v_status, v_hash, v_expires, v_attempts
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
  else
    update public.carpool_participants
      set status = 'completed', handed_over_at = now(), handover_code_hash = null,
          handover_code_expires_at = null, handover_code_attempts = 0
    where id = p_participant_id;
  end if;
  return true;
end;
$$;

revoke all on function public.carpool_issue_safety_code(uuid,text) from public, anon;
revoke all on function public.carpool_verify_safety_code(uuid,text,text) from public, anon;
grant execute on function public.carpool_issue_safety_code(uuid,text) to authenticated;
grant execute on function public.carpool_verify_safety_code(uuid,text,text) to authenticated;