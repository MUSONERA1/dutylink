-- Phase 7: member status and the request workflow.
--
-- A member reports sickness or asks for a break. People with HANDLE_REQUESTS approve or reject with a
-- comment. An approved request makes the member unavailable for those days (rows in
-- member_unavailability, which scheduling, auto-fill and the picker already read; the trigger of Phase 8
-- flags slots that now need a replacement and tells the schedulers). The status returns to Normal
-- by itself at the end date, or early after "I am back" is confirmed.
-- ===========================================================================

create table public.availability_requests (
  id               uuid primary key default gen_random_uuid(),
  group_id         uuid not null references public.groups (id) on delete cascade,
  user_id          uuid not null references public.profiles (id) on delete cascade,
  kind             text not null check (kind in ('SICK', 'BREAK')),
  starts_on        date not null,
  ends_on          date not null,
  note             text check (note is null or char_length(note) <= 500),
  medical_path     text,
  status           text not null default 'PENDING'
                   check (status in ('PENDING', 'APPROVED', 'REJECTED', 'CANCELLED', 'ENDED')),
  decided_by       uuid references public.profiles (id),
  decided_at       timestamptz,
  decision_comment text check (decision_comment is null or char_length(decision_comment) <= 500),
  back_requested_at timestamptz,
  ended_early_at   timestamptz,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  check (ends_on >= starts_on and ends_on - starts_on <= 366)
);
create index availability_requests_group on public.availability_requests (group_id, status, starts_on);
create index availability_requests_user on public.availability_requests (user_id, starts_on);
create trigger availability_requests_set_updated_at before update on public.availability_requests
  for each row execute function public.set_updated_at();

alter table public.member_unavailability
  add column request_id uuid references public.availability_requests (id) on delete cascade;

alter table public.availability_requests enable row level security;
-- A request, with its note and attachment, is for its owner and for the people who handle requests.
create policy "requests: owner or handlers" on public.availability_requests for select to authenticated
  using (user_id = (select auth.uid()) or private.me_has_permission(group_id, 'HANDLE_REQUESTS'));
revoke all on public.availability_requests from anon, authenticated;
grant select on public.availability_requests to authenticated;

-- ---------------------------------------------------------------------------
-- Medical notes: a private bucket, <group id>/<user id>/<file>; only the owner and handlers read.
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('medical-notes', 'medical-notes', false, 5242880, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do nothing;

create policy "medical-notes: owner and handlers read"
  on storage.objects for select to authenticated
  using (bucket_id = 'medical-notes'
         and ((storage.foldername(name))[2] = (select auth.uid())::text
              or private.me_has_permission(private.uuid_or_null((storage.foldername(name))[1]), 'HANDLE_REQUESTS')));

create policy "medical-notes: owner uploads"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'medical-notes'
              and (storage.foldername(name))[2] = (select auth.uid())::text
              and private.me_in_group(private.uuid_or_null((storage.foldername(name))[1])));

create policy "medical-notes: owner deletes"
  on storage.objects for delete to authenticated
  using (bucket_id = 'medical-notes' and (storage.foldername(name))[2] = (select auth.uid())::text);

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create function private.local_today(p_group uuid)
returns date
language sql
stable
security definer
set search_path = ''
as $$
  select (now() at time zone g.timezone)::date from public.groups g where g.id = p_group;
$$;
revoke all on function private.local_today(uuid) from public, anon, authenticated;

-- Approving makes the person unavailable from the first day 00:00 to the end of the last day (group time).
create function private.apply_request(r public.availability_requests)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  tz text;
begin
  select timezone into tz from public.groups where id = r.group_id;
  insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at, reason, created_by, request_id)
  values (r.group_id, r.user_id, r.kind,
          r.starts_on::timestamp at time zone tz,
          (r.ends_on + 1)::timestamp at time zone tz,
          r.note, r.decided_by, r.id);
end;
$$;
revoke all on function private.apply_request(public.availability_requests) from public, anon, authenticated;

create function private.notify_handlers(p_group uuid, p_except uuid, p_type text, p_payload jsonb)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications (user_id, type, payload)
  select m.user_id, p_type, p_payload
    from public.group_members m
   where m.group_id = p_group and m.status = 'ACTIVE' and m.user_id <> p_except
     and private.has_permission(p_group, m.user_id, 'HANDLE_REQUESTS');
$$;
revoke all on function private.notify_handlers(uuid, uuid, text, jsonb) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Members: ask, cancel, "I am back"
-- ---------------------------------------------------------------------------
create function public.create_availability_request(
  p_group uuid, p_kind text, p_starts_on date, p_ends_on date, p_note text default null,
  p_medical_path text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
  rid uuid;
  r public.availability_requests;
  mine_name text;
  auto boolean;
begin
  if p_kind not in ('SICK', 'BREAK') then
    raise exception 'the status must be sick or a break' using errcode = '22023';
  end if;
  if p_starts_on is null or p_ends_on is null or p_ends_on < p_starts_on then
    raise exception 'the end date cannot be before the start date' using errcode = '22023';
  end if;
  if p_ends_on - p_starts_on > 366 then
    raise exception 'a request can cover at most a year' using errcode = '22023';
  end if;
  if p_ends_on < private.local_today(p_group) then
    raise exception 'the period is already over' using errcode = '22023';
  end if;
  if p_note is not null and char_length(p_note) > 500 then
    raise exception 'the note is too long' using errcode = '22023';
  end if;
  if p_medical_path is not null and p_medical_path not like p_group::text || '/' || me::text || '/%' then
    raise exception 'the attachment must be uploaded by you for this group' using errcode = '22023';
  end if;
  if exists (
    select 1 from public.availability_requests q
     where q.group_id = p_group and q.user_id = me and q.status in ('PENDING', 'APPROVED')
       and q.starts_on <= p_ends_on and q.ends_on >= p_starts_on
  ) then
    raise exception 'you already have a request for these days' using errcode = 'P0001';
  end if;

  -- People who handle requests themselves have nobody above them: their own request counts at once.
  auto := private.has_permission(p_group, me, 'HANDLE_REQUESTS');
  insert into public.availability_requests (group_id, user_id, kind, starts_on, ends_on, note, medical_path,
                                            status, decided_by, decided_at, decision_comment)
  values (p_group, me, p_kind, p_starts_on, p_ends_on, nullif(btrim(coalesce(p_note, '')), ''), p_medical_path,
          case when auto then 'APPROVED' else 'PENDING' end,
          case when auto then me end, case when auto then now() end,
          case when auto then 'Approved automatically (you handle requests)' end)
  returning id into rid;
  select * into r from public.availability_requests where id = rid;
  select display_name into mine_name from public.profiles where id = me;

  if auto then
    perform private.apply_request(r);
  else
    perform private.notify_handlers(p_group, me, 'request_new', jsonb_build_object(
      'request_id', rid, 'group_id', p_group, 'kind', p_kind, 'name', mine_name,
      'starts_on', p_starts_on, 'ends_on', p_ends_on));
  end if;
  perform private.write_audit(p_group, me, 'request.created', 'availability_request', rid, null,
    jsonb_build_object('kind', p_kind, 'starts_on', p_starts_on, 'ends_on', p_ends_on, 'auto', auto));
  return rid;
end;
$$;

create function public.cancel_availability_request(p_request uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.availability_requests;
  me uuid := auth.uid();
begin
  select * into r from public.availability_requests where id = p_request;
  if not found or me is null or r.user_id <> me then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if r.status <> 'PENDING' then
    raise exception 'only a request that waits for an answer can be cancelled' using errcode = '22023';
  end if;
  update public.availability_requests set status = 'CANCELLED' where id = p_request;
  perform private.write_audit(r.group_id, me, 'request.cancelled', 'availability_request', p_request, null, null);
end;
$$;

create function public.i_am_back(p_request uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.availability_requests;
  me uuid := auth.uid();
  mine_name text;
begin
  select * into r from public.availability_requests where id = p_request;
  if not found or me is null or r.user_id <> me then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if r.status <> 'APPROVED' or r.ends_on < private.local_today(r.group_id) then
    raise exception 'there is no running status to end' using errcode = '22023';
  end if;
  -- A person who handles requests is their own confirmer.
  if private.has_permission(r.group_id, me, 'HANDLE_REQUESTS') then
    perform public.end_availability_request(p_request, 'Back at work');
    return;
  end if;
  update public.availability_requests set back_requested_at = now() where id = p_request;
  select display_name into mine_name from public.profiles where id = me;
  perform private.notify_handlers(r.group_id, me, 'request_back', jsonb_build_object(
    'request_id', p_request, 'group_id', r.group_id, 'name', mine_name));
end;
$$;

-- ---------------------------------------------------------------------------
-- Handlers: approve, reject, end early
-- ---------------------------------------------------------------------------
create function public.decide_availability_request(p_request uuid, p_approve boolean, p_comment text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.availability_requests;
  me uuid;
begin
  select * into r from public.availability_requests where id = p_request;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(r.group_id, 'HANDLE_REQUESTS');
  if r.user_id = me then
    raise exception 'you cannot decide your own request' using errcode = 'P0001';
  end if;
  if r.status <> 'PENDING' then
    raise exception 'this request was already answered' using errcode = '22023';
  end if;
  if p_comment is not null and char_length(p_comment) > 500 then
    raise exception 'the comment is too long' using errcode = '22023';
  end if;
  update public.availability_requests
     set status = case when p_approve then 'APPROVED' else 'REJECTED' end,
         decided_by = me, decided_at = now(), decision_comment = nullif(btrim(coalesce(p_comment, '')), '')
   where id = p_request
   returning * into r;
  if p_approve then
    perform private.apply_request(r);
  end if;
  perform private.notify(r.user_id, 'request_decided', jsonb_build_object(
    'request_id', p_request, 'group_id', r.group_id, 'approved', p_approve, 'kind', r.kind,
    'starts_on', r.starts_on, 'ends_on', r.ends_on, 'comment', r.decision_comment));
  perform private.write_audit(r.group_id, me, case when p_approve then 'request.approved' else 'request.rejected' end,
    'availability_request', p_request, jsonb_build_object('status', 'PENDING'),
    jsonb_build_object('status', r.status, 'comment', r.decision_comment));
end;
$$;

-- Ends an approved status now (the person is back). The unavailability stops at this moment.
create function public.end_availability_request(p_request uuid, p_comment text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r public.availability_requests;
  me uuid;
begin
  select * into r from public.availability_requests where id = p_request;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := coalesce(private.require_permission(r.group_id, 'HANDLE_REQUESTS'), auth.uid());
  if r.status <> 'APPROVED' then
    raise exception 'only a running status can be ended' using errcode = '22023';
  end if;
  -- Not started yet: the period simply disappears; started: it stops now.
  delete from public.member_unavailability where request_id = p_request and starts_at >= now();
  update public.member_unavailability set ends_at = now() where request_id = p_request and ends_at > now();
  update public.availability_requests
     set status = 'ENDED', ended_early_at = now(), decided_by = me,
         decision_comment = coalesce(nullif(btrim(coalesce(p_comment, '')), ''), decision_comment)
   where id = p_request;
  perform private.notify(r.user_id, 'request_ended', jsonb_build_object(
    'request_id', p_request, 'group_id', r.group_id, 'early', true));
  perform private.write_audit(r.group_id, me, 'request.ended_early', 'availability_request', p_request, null, null);
end;
$$;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------
-- scope 'mine': my own requests; 'inbox': what the group's handlers see (needs HANDLE_REQUESTS).
create function public.list_availability_requests(p_group uuid, p_scope text default 'mine')
returns table (
  id uuid, user_id uuid, display_name text, rank_title text, kind text, starts_on date, ends_on date,
  note text, medical_path text, status text, decision_comment text, decided_by_name text,
  decided_at timestamptz, back_requested_at timestamptz, created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
begin
  if p_scope = 'inbox' then
    perform private.require_permission(p_group, 'HANDLE_REQUESTS');
  elsif p_scope <> 'mine' then
    raise exception 'scope must be mine or inbox' using errcode = '22023';
  end if;
  return query
    select q.id, q.user_id, p.display_name, gm.rank_title, q.kind, q.starts_on, q.ends_on, q.note, q.medical_path,
           q.status, q.decision_comment, d.display_name, q.decided_at, q.back_requested_at, q.created_at
      from public.availability_requests q
      join public.profiles p on p.id = q.user_id
      left join public.group_members gm on gm.group_id = q.group_id and gm.user_id = q.user_id
      left join public.profiles d on d.id = q.decided_by
     where q.group_id = p_group and (p_scope = 'inbox' or q.user_id = me)
     order by (q.status = 'PENDING') desc, q.created_at desc;
end;
$$;

-- Where I stand today in this group: NORMAL, SICK or BREAK, plus a waiting request if any.
create function public.my_status(p_group uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
  today date := private.local_today(p_group);
  cur public.availability_requests;
  pending public.availability_requests;
begin
  select * into cur from public.availability_requests q
   where q.group_id = p_group and q.user_id = me and q.status = 'APPROVED'
     and q.starts_on <= today and q.ends_on >= today
   order by q.starts_on desc limit 1;
  select * into pending from public.availability_requests q
   where q.group_id = p_group and q.user_id = me and q.status = 'PENDING'
   order by q.created_at desc limit 1;
  return jsonb_build_object(
    'status', coalesce(cur.kind, 'NORMAL'),
    'request_id', cur.id, 'starts_on', cur.starts_on, 'ends_on', cur.ends_on,
    'back_requested', cur.back_requested_at is not null,
    'pending_request_id', pending.id, 'pending_kind', pending.kind,
    'pending_starts_on', pending.starts_on, 'pending_ends_on', pending.ends_on);
end;
$$;

-- Number waiting for the handlers (the badge on the inbox).
create function public.pending_request_count(p_group uuid)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_permission(p_group, 'HANDLE_REQUESTS');
  return (select count(*)::integer from public.availability_requests q
           where q.group_id = p_group and (q.status = 'PENDING' or (q.status = 'APPROVED' and q.back_requested_at is not null)));
end;
$$;

-- ---------------------------------------------------------------------------
-- The status returns to Normal by itself after the last day
-- ---------------------------------------------------------------------------
create function private.end_expired_requests()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  r record;
  n integer := 0;
begin
  for r in
    select q.id, q.user_id, q.group_id from public.availability_requests q
     where q.status = 'APPROVED' and q.ends_on < private.local_today(q.group_id)
  loop
    update public.availability_requests set status = 'ENDED' where id = r.id;
    perform private.notify(r.user_id, 'request_ended', jsonb_build_object(
      'request_id', r.id, 'group_id', r.group_id, 'early', false));
    n := n + 1;
  end loop;
  return n;
end;
$$;
revoke all on function private.end_expired_requests() from public, anon, authenticated;

do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('end-expired-requests', '11 * * * *', 'select private.end_expired_requests()');
  end if;
end
$$;

revoke all on function
  public.create_availability_request(uuid, text, date, date, text, text),
  public.cancel_availability_request(uuid),
  public.i_am_back(uuid),
  public.decide_availability_request(uuid, boolean, text),
  public.end_availability_request(uuid, text),
  public.list_availability_requests(uuid, text),
  public.my_status(uuid),
  public.pending_request_count(uuid)
  from public, anon;
grant execute on function
  public.create_availability_request(uuid, text, date, date, text, text),
  public.cancel_availability_request(uuid),
  public.i_am_back(uuid),
  public.decide_availability_request(uuid, boolean, text),
  public.end_availability_request(uuid, text),
  public.list_availability_requests(uuid, text),
  public.my_status(uuid),
  public.pending_request_count(uuid)
  to authenticated;
