-- Owner request (2026-11-30):
--   1. The group admin makes the kinds of request members can send (sick, break, leave, training ...)
--      and chooses, for each kind, the member(s) who confirm it.
--   2. Making tables belongs to the admin, who can give the right to a member or take it back
--      (leader roles cannot hold it).
--   3. Tables: named columns (Kitchen, Gate ...) each needing a number of people, and rows that are the
--      days of the week, the calendar days of a chosen interval, or rows the maker names. Each filled
--      copy is a sheet for its period: filled by hand, by swapping people, from a past sheet, or
--      automatically and at random (fair: whoever was placed least on this and the last sheets goes
--      first, nobody twice in a row, nobody who is away); saved, and shared with the group (a table in
--      the chat) and with the people placed (a notification).

-- ===========================================================================
-- 1. Kinds of request, each with its own approvers
-- ===========================================================================
create table public.request_types (
  id                uuid primary key default gen_random_uuid(),
  group_id          uuid not null references public.groups (id) on delete cascade,
  name              text not null check (char_length(btrim(name)) between 1 and 40),
  -- SICK and BREAK are the two kinds every group starts with; the admin's own kinds are OTHER.
  kind              text not null default 'OTHER' check (kind in ('SICK', 'BREAK', 'OTHER')),
  -- An approved request keeps the person out of schedules, tasks and tables for those days.
  makes_unavailable boolean not null default true,
  active            boolean not null default true,
  sort_order        integer not null default 0,
  created_at        timestamptz not null default now()
);
create unique index request_types_name on public.request_types (group_id, lower(btrim(name)));

create table public.request_type_approvers (
  type_id uuid not null references public.request_types (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  primary key (type_id, user_id)
);

alter table public.request_types enable row level security;
alter table public.request_type_approvers enable row level security;
revoke all on public.request_types, public.request_type_approvers from anon, authenticated;

alter table public.availability_requests
  add column type_id uuid references public.request_types (id) on delete set null;
alter table public.availability_requests drop constraint availability_requests_kind_check;
alter table public.availability_requests add constraint availability_requests_kind_check
  check (kind in ('SICK', 'BREAK', 'OTHER'));

-- Every group starts with Sick and Break.
create function private.ensure_request_types(p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.request_types where group_id = p_group) then
    insert into public.request_types (group_id, name, kind, sort_order)
    values (p_group, 'Sick', 'SICK', 0), (p_group, 'Break', 'BREAK', 1);
  end if;
end;
$$;
revoke all on function private.ensure_request_types(uuid) from public, anon, authenticated;

-- Who may confirm a request: the approvers chosen for its kind; when none are chosen, the leaders
-- who handle requests. The group admin always may. Nobody confirms their own.
create function private.can_decide_request(r public.availability_requests, uid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select uid is not null and r.user_id <> uid and private.is_member(r.group_id, uid) and (
    private.is_group_admin(r.group_id, uid)
    or case
         when r.type_id is not null
              and exists (select 1 from public.request_type_approvers a where a.type_id = r.type_id)
           then exists (select 1 from public.request_type_approvers a where a.type_id = r.type_id and a.user_id = uid)
         else private.has_permission(r.group_id, uid, 'HANDLE_REQUESTS')
       end);
$$;
revoke all on function private.can_decide_request(public.availability_requests, uuid) from public, anon, authenticated;

-- An approved request blocks the days only when its kind says so (an own kind blocks as LEAVE).
create or replace function private.apply_request(r public.availability_requests)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  tz text;
begin
  if r.type_id is not null
     and not coalesce((select t.makes_unavailable from public.request_types t where t.id = r.type_id), true) then
    return;
  end if;
  select timezone into tz from public.groups where id = r.group_id;
  insert into public.member_unavailability (group_id, user_id, kind, starts_at, ends_at, reason, created_by, request_id)
  values (r.group_id, r.user_id, case when r.kind in ('SICK', 'BREAK') then r.kind else 'LEAVE' end,
          r.starts_on::timestamp at time zone tz,
          (r.ends_on + 1)::timestamp at time zone tz,
          r.note, r.decided_by, r.id);
end;
$$;
revoke all on function private.apply_request(public.availability_requests) from public, anon, authenticated;

create function public.list_request_types(p_group uuid)
returns table (
  id uuid, name text, kind text, makes_unavailable boolean, active boolean, sort_order integer, approvers jsonb
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_member(p_group);
  perform private.ensure_request_types(p_group);
  return query
    select t.id, t.name, t.kind, t.makes_unavailable, t.active, t.sort_order,
           coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'name', p.display_name) order by p.display_name)
                       from public.request_type_approvers a join public.profiles p on p.id = a.user_id
                      where a.type_id = t.id), '[]'::jsonb)
      from public.request_types t
     where t.group_id = p_group
     order by t.sort_order, t.name;
end;
$$;
revoke all on function public.list_request_types(uuid) from public, anon;
grant execute on function public.list_request_types(uuid) to authenticated;

-- The admin adds a kind (p_type null) or changes one, with its approvers.
create function public.save_request_type(
  p_group uuid, p_type uuid, p_name text, p_makes_unavailable boolean, p_approvers uuid[], p_active boolean default true
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'MANAGE_GROUP_SETTINGS');
  tid uuid := p_type;
  u uuid;
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 40 then
    raise exception 'the name must be 1 to 40 characters' using errcode = '22023';
  end if;
  if cardinality(coalesce(p_approvers, '{}')) > 20 then
    raise exception 'choose at most 20 people to confirm' using errcode = '22023';
  end if;
  foreach u in array coalesce(p_approvers, '{}') loop
    if not exists (select 1 from public.group_members m where m.group_id = p_group and m.user_id = u and m.status = 'ACTIVE') then
      raise exception 'every person who confirms must be an active member of the group' using errcode = '22023';
    end if;
  end loop;
  perform private.ensure_request_types(p_group);
  if exists (select 1 from public.request_types t where t.group_id = p_group
              and lower(btrim(t.name)) = lower(btrim(p_name)) and t.id is distinct from tid) then
    raise exception 'there is already a kind of request with this name' using errcode = 'P0001';
  end if;
  if tid is null then
    insert into public.request_types (group_id, name, makes_unavailable, active, sort_order)
    values (p_group, btrim(p_name), coalesce(p_makes_unavailable, true), coalesce(p_active, true),
            (select coalesce(max(sort_order), 0) + 1 from public.request_types where group_id = p_group))
    returning id into tid;
  else
    update public.request_types
       set name = btrim(p_name), makes_unavailable = coalesce(p_makes_unavailable, true),
           active = coalesce(p_active, true)
     where id = tid and group_id = p_group;
    if not found then
      raise exception 'forbidden' using errcode = '42501';
    end if;
  end if;
  delete from public.request_type_approvers where type_id = tid;
  insert into public.request_type_approvers (type_id, user_id)
  select tid, x from (select distinct unnest(coalesce(p_approvers, '{}')) as x) d;
  perform private.write_audit(p_group, me, 'request_type.saved', 'request_type', tid, null,
    jsonb_build_object('name', btrim(p_name), 'approvers', cardinality(coalesce(p_approvers, '{}'))));
  return tid;
end;
$$;
revoke all on function public.save_request_type(uuid, uuid, text, boolean, uuid[], boolean) from public, anon;
grant execute on function public.save_request_type(uuid, uuid, text, boolean, uuid[], boolean) to authenticated;

-- A member sends a request of a kind. It is confirmed at once when the sender may confirm that kind.
create function public.create_typed_request(
  p_type uuid, p_starts_on date, p_ends_on date, p_note text default null, p_medical_path text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.request_types;
  me uuid;
  rid uuid;
  r public.availability_requests;
  mine_name text;
  auto boolean;
  has_approvers boolean;
begin
  select * into t from public.request_types where id = p_type;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_member(t.group_id);
  if not t.active then
    raise exception 'this kind of request is not used any more' using errcode = '22023';
  end if;
  if p_starts_on is null or p_ends_on is null or p_ends_on < p_starts_on then
    raise exception 'the end date cannot be before the start date' using errcode = '22023';
  end if;
  if p_ends_on - p_starts_on > 366 then
    raise exception 'a request can cover at most a year' using errcode = '22023';
  end if;
  if p_ends_on < private.local_today(t.group_id) then
    raise exception 'the period is already over' using errcode = '22023';
  end if;
  if p_note is not null and char_length(p_note) > 500 then
    raise exception 'the note is too long' using errcode = '22023';
  end if;
  if p_medical_path is not null and p_medical_path not like t.group_id::text || '/' || me::text || '/%' then
    raise exception 'the attachment must be uploaded by you for this group' using errcode = '22023';
  end if;
  if exists (
    select 1 from public.availability_requests q
     where q.group_id = t.group_id and q.user_id = me and q.status in ('PENDING', 'APPROVED')
       and q.starts_on <= p_ends_on and q.ends_on >= p_starts_on
  ) then
    raise exception 'you already have a request for these days' using errcode = 'P0001';
  end if;
  has_approvers := exists (select 1 from public.request_type_approvers a where a.type_id = p_type);
  auto := private.is_group_admin(t.group_id, me)
          or (has_approvers and exists (select 1 from public.request_type_approvers a where a.type_id = p_type and a.user_id = me))
          or (not has_approvers and private.has_permission(t.group_id, me, 'HANDLE_REQUESTS'));
  insert into public.availability_requests (group_id, user_id, kind, type_id, starts_on, ends_on, note, medical_path,
                                            status, decided_by, decided_at, decision_comment)
  values (t.group_id, me, t.kind, p_type, p_starts_on, p_ends_on, nullif(btrim(coalesce(p_note, '')), ''), p_medical_path,
          case when auto then 'APPROVED' else 'PENDING' end,
          case when auto then me end, case when auto then now() end,
          case when auto then 'Confirmed automatically (you confirm this kind of request)' end)
  returning id into rid;
  select * into r from public.availability_requests where id = rid;
  select display_name into mine_name from public.profiles where id = me;
  if auto then
    perform private.apply_request(r);
  else
    insert into public.notifications (user_id, type, payload)
    select m.user_id, 'request_new', jsonb_build_object(
             'request_id', rid, 'group_id', t.group_id, 'kind', t.kind, 'type_name', t.name, 'name', mine_name,
             'starts_on', p_starts_on, 'ends_on', p_ends_on)
      from public.group_members m
     where m.group_id = t.group_id and m.status = 'ACTIVE' and private.can_decide_request(r, m.user_id);
  end if;
  perform private.write_audit(t.group_id, me, 'request.created', 'availability_request', rid, null,
    jsonb_build_object('kind', t.kind, 'type', t.name, 'starts_on', p_starts_on, 'ends_on', p_ends_on, 'auto', auto));
  return rid;
end;
$$;
revoke all on function public.create_typed_request(uuid, date, date, text, text) from public, anon;
grant execute on function public.create_typed_request(uuid, date, date, text, text) to authenticated;

create or replace function public.decide_availability_request(p_request uuid, p_approve boolean, p_comment text default null)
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
  if not found or me is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if r.user_id = me then
    raise exception 'you cannot decide your own request' using errcode = 'P0001';
  end if;
  if not private.can_decide_request(r, me) then
    raise exception 'forbidden' using errcode = '42501';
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
    'type_name', (select t.name from public.request_types t where t.id = r.type_id),
    'starts_on', r.starts_on, 'ends_on', r.ends_on, 'comment', r.decision_comment));
  perform private.write_audit(r.group_id, me, case when p_approve then 'request.approved' else 'request.rejected' end,
    'availability_request', p_request, jsonb_build_object('status', 'PENDING'),
    jsonb_build_object('status', r.status, 'comment', r.decision_comment));
end;
$$;

create or replace function public.end_availability_request(p_request uuid, p_comment text default null)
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
  -- Whoever may confirm it ends it; so does the person whose own request was confirmed at once.
  if not found or me is null
     or not (private.can_decide_request(r, me) or (r.user_id = me and r.decided_by = me)) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if r.status <> 'APPROVED' then
    raise exception 'only a running status can be ended' using errcode = '22023';
  end if;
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

-- The inbox: the requests this person may confirm. 'mine': my own requests.
drop function public.list_availability_requests(uuid, text);
create function public.list_availability_requests(p_group uuid, p_scope text default 'mine')
returns table (
  id uuid, user_id uuid, display_name text, rank_title text, kind text, starts_on date, ends_on date,
  note text, medical_path text, status text, decision_comment text, decided_by_name text,
  decided_at timestamptz, back_requested_at timestamptz, created_at timestamptz, type_id uuid, type_name text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
begin
  if p_scope not in ('mine', 'inbox') then
    raise exception 'scope must be mine or inbox' using errcode = '22023';
  end if;
  return query
    select q.id, q.user_id, p.display_name, gm.rank_title, q.kind, q.starts_on, q.ends_on, q.note, q.medical_path,
           q.status, q.decision_comment, d.display_name, q.decided_at, q.back_requested_at, q.created_at,
           q.type_id, t.name
      from public.availability_requests q
      join public.profiles p on p.id = q.user_id
      left join public.group_members gm on gm.group_id = q.group_id and gm.user_id = q.user_id
      left join public.profiles d on d.id = q.decided_by
      left join public.request_types t on t.id = q.type_id
     where q.group_id = p_group
       and ((p_scope = 'mine' and q.user_id = me) or (p_scope = 'inbox' and private.can_decide_request(q, me)))
     order by (q.status = 'PENDING') desc, q.created_at desc;
end;
$$;
revoke all on function public.list_availability_requests(uuid, text) from public, anon;
grant execute on function public.list_availability_requests(uuid, text) to authenticated;

create or replace function public.pending_request_count(p_group uuid)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
begin
  return (select count(*)::integer from public.availability_requests q
           where q.group_id = p_group
             and (q.status = 'PENDING' or (q.status = 'APPROVED' and q.back_requested_at is not null))
             and private.can_decide_request(q, me));
end;
$$;

create or replace function public.my_status(p_group uuid)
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
    'type_name', (select t.name from public.request_types t where t.id = cur.type_id),
    'request_id', cur.id, 'starts_on', cur.starts_on, 'ends_on', cur.ends_on,
    'back_requested', cur.back_requested_at is not null,
    'pending_request_id', pending.id, 'pending_kind', pending.kind,
    'pending_type_name', (select t.name from public.request_types t where t.id = pending.type_id),
    'pending_starts_on', pending.starts_on, 'pending_ends_on', pending.ends_on);
end;
$$;

-- ===========================================================================
-- 2. Making tables: the admin, and the members the admin gives the right to
-- ===========================================================================
-- MANAGE_TABLES is not a responsibility a leader role can hold (roles keep the nine of the guide):
-- the admin always has it and gives it to, or takes it from, one member at a time.
create table public.member_grants (
  group_id   uuid not null references public.groups (id) on delete cascade,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  permission text not null check (permission in ('MANAGE_TABLES')),
  granted_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  primary key (group_id, user_id, permission)
);
alter table public.member_grants enable row level security;
revoke all on public.member_grants from anon, authenticated;

-- What a person may do: everything (and making tables) for the admin; otherwise their role's
-- responsibilities plus what the admin granted to them personally.
create or replace function private.permissions_of(gid uuid, uid uuid)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when private.is_group_admin(gid, uid) then private.all_permissions() || array['MANAGE_TABLES']::text[]
    when not exists (select 1 from public.group_members m
                      where m.group_id = gid and m.user_id = uid and m.status = 'ACTIVE') then '{}'::text[]
    else array(
      select distinct x from unnest(
        coalesce((select r.permissions
                    from public.group_members m
                    join public.roles r on r.id = m.role_id and r.group_id = m.group_id
                   where m.group_id = gid and m.user_id = uid and m.status = 'ACTIVE'), '{}'::text[])
        || coalesce((select array_agg(g.permission) from public.member_grants g
                      where g.group_id = gid and g.user_id = uid), '{}'::text[])
      ) x order by x)
  end;
$$;

create function public.grant_permission(p_group uuid, p_user uuid, p_permission text, p_on boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_admin(p_group);
begin
  if p_permission is null or p_permission not in ('MANAGE_TABLES') then
    raise exception 'this right cannot be given to one person' using errcode = '22023';
  end if;
  if not exists (select 1 from public.group_members m where m.group_id = p_group and m.user_id = p_user and m.status = 'ACTIVE') then
    raise exception 'the person must be an active member of the group' using errcode = '22023';
  end if;
  if coalesce(p_on, false) then
    insert into public.member_grants (group_id, user_id, permission, granted_by)
    values (p_group, p_user, p_permission, me) on conflict do nothing;
  else
    delete from public.member_grants where group_id = p_group and user_id = p_user and permission = p_permission;
  end if;
  perform private.write_audit(p_group, me, case when coalesce(p_on, false) then 'grant.added' else 'grant.removed' end,
    'member', p_user, null, jsonb_build_object('permission', p_permission));
end;
$$;
revoke all on function public.grant_permission(uuid, uuid, text, boolean) from public, anon;
grant execute on function public.grant_permission(uuid, uuid, text, boolean) to authenticated;

create function public.list_member_grants(p_group uuid)
returns table (user_id uuid, permission text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_admin(p_group);
  return query select g.user_id, g.permission from public.member_grants g where g.group_id = p_group;
end;
$$;
revoke all on function public.list_member_grants(uuid) from public, anon;
grant execute on function public.list_member_grants(uuid) to authenticated;

-- ===========================================================================
-- 3. Tables
-- ===========================================================================
-- A table has named columns (each needing a number of people) and rows of one of three kinds:
--   WEEKDAYS  the chosen days of the week; a sheet is one week.
--   DATES     every calendar day of the interval chosen for the sheet (only the chosen days of the week).
--   CUSTOM    rows the maker names (Team A, Room 1 ...); a sheet covers the interval chosen for it.
-- Each filled copy of a table is a sheet for its period: saved as a draft, filled again from a past
-- sheet or automatically, shared with the group and the people placed.
create table public.rosters (
  id         uuid primary key default gen_random_uuid(),
  group_id   uuid not null references public.groups (id) on delete cascade,
  name       text not null check (char_length(btrim(name)) between 1 and 60),
  row_kind   text not null default 'WEEKDAYS' check (row_kind in ('WEEKDAYS', 'DATES', 'CUSTOM')),
  -- 1 = Monday ... 7 = Sunday
  days       smallint[] not null default '{1,2,3,4,5,6,7}'
             check (cardinality(days) between 1 and 7 and days <@ array[1,2,3,4,5,6,7]::smallint[]),
  row_names  text[] not null default '{}',
  -- [{"name": "Kitchen", "people": 2}, ...]
  columns    jsonb not null,
  -- who may be placed; empty = every active member
  pool       uuid[] not null default '{}',
  created_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index rosters_group on public.rosters (group_id);

create table public.roster_sheets (
  roster_id    uuid not null references public.rosters (id) on delete cascade,
  period_start date not null,
  period_end   date not null,
  -- {"<row key>|<column index>": ["<user id>", ...]}; the row key is the day of the week (1-7), the
  -- date (YYYY-MM-DD) or the row number (0, 1, ...)
  cells        jsonb not null default '{}'::jsonb,
  status       text not null default 'DRAFT' check (status in ('DRAFT', 'SHARED')),
  saved_by     uuid references public.profiles (id),
  saved_at     timestamptz,
  shared_at    timestamptz,
  primary key (roster_id, period_start),
  check (period_end >= period_start and period_end - period_start <= 366)
);
alter table public.rosters enable row level security;
alter table public.roster_sheets enable row level security;
revoke all on public.rosters, public.roster_sheets from anon, authenticated;

create function private.monday_of(d date)
returns date
language sql
immutable
set search_path = ''
as $$
  select d - (extract(isodow from d)::integer - 1);
$$;
revoke all on function private.monday_of(date) from public, anon, authenticated;

-- The period of a sheet: the whole week for WEEKDAYS; otherwise from the first day chosen to the last
-- day chosen (a saved sheet keeps its own last day when none is given).
create function private.sheet_period(ro public.rosters, p_start date, p_end date, out ps date, out pe date)
returns record
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  saved_end date;
begin
  if p_start is null then
    raise exception 'choose the first day' using errcode = '22023';
  end if;
  if ro.row_kind = 'WEEKDAYS' then
    ps := private.monday_of(p_start);
    pe := ps + 6;
    return;
  end if;
  ps := p_start;
  select s.period_end into saved_end from public.roster_sheets s where s.roster_id = ro.id and s.period_start = p_start;
  pe := coalesce(p_end, saved_end, p_start + 6);
  if pe < ps then
    raise exception 'the last day cannot be before the first day' using errcode = '22023';
  end if;
  if ro.row_kind = 'DATES' and pe - ps > 61 then
    raise exception 'a table of calendar days covers at most 62 days' using errcode = '22023';
  end if;
  if pe - ps > 366 then
    raise exception 'a table covers at most a year' using errcode = '22023';
  end if;
end;
$$;
revoke all on function private.sheet_period(public.rosters, date, date) from public, anon, authenticated;

-- The rows of a sheet in order: their key (in the cells), label (in the chat table) and date (none
-- for named rows).
create function private.sheet_rows(ro public.rosters, ps date, pe date)
returns table (ord integer, key text, label text, on_date date)
language sql
stable
security definer
set search_path = ''
as $$
  select * from (
    select (row_number() over (order by d))::integer - 1, d::text,
           to_char(private.monday_of(ps) + d - 1, 'Dy DD Mon'), private.monday_of(ps) + d - 1
      from unnest(ro.days) as d
     where ro.row_kind = 'WEEKDAYS'
    union all
    select (row_number() over (order by x))::integer - 1, to_char(x, 'YYYY-MM-DD'), to_char(x, 'Dy DD Mon'), x::date
      from generate_series(ps::timestamp, pe::timestamp, interval '1 day') as x
     where ro.row_kind = 'DATES' and extract(isodow from x)::smallint = any (ro.days)
    union all
    select (n - 1)::integer, (n - 1)::text, nm, null::date
      from unnest(ro.row_names) with ordinality as t(nm, n)
     where ro.row_kind = 'CUSTOM'
  ) r
  order by 1;
$$;
revoke all on function private.sheet_rows(public.rosters, date, date) from public, anon, authenticated;

create function private.check_roster(
  p_name text, p_row_kind text, p_days smallint[], p_row_names text[], p_columns jsonb, p_pool uuid[], p_group uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  c jsonb;
  u uuid;
  nm text;
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'the name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if p_row_kind is null or p_row_kind not in ('WEEKDAYS', 'DATES', 'CUSTOM') then
    raise exception 'choose what the rows are' using errcode = '22023';
  end if;
  if p_row_kind in ('WEEKDAYS', 'DATES')
     and (p_days is null or cardinality(p_days) not between 1 and 7 or not (p_days <@ array[1,2,3,4,5,6,7]::smallint[])) then
    raise exception 'choose at least one day of the week' using errcode = '22023';
  end if;
  if p_row_kind = 'CUSTOM' then
    if cardinality(coalesce(p_row_names, '{}')) not between 1 and 60 then
      raise exception 'a table needs 1 to 60 rows' using errcode = '22023';
    end if;
    foreach nm in array p_row_names loop
      if char_length(btrim(coalesce(nm, ''))) not between 1 and 40 then
        raise exception 'every row needs a name of 1 to 40 characters' using errcode = '22023';
      end if;
    end loop;
    if (select count(distinct lower(btrim(x))) from unnest(p_row_names) x) <> cardinality(p_row_names) then
      raise exception 'two rows have the same name' using errcode = '22023';
    end if;
  end if;
  if jsonb_typeof(p_columns) <> 'array' or jsonb_array_length(p_columns) not between 1 and 12 then
    raise exception 'a table needs 1 to 12 columns' using errcode = '22023';
  end if;
  for c in select * from jsonb_array_elements(p_columns) loop
    if char_length(btrim(coalesce(c ->> 'name', ''))) not between 1 and 40
       or coalesce((c ->> 'people')::integer, 0) not between 1 and 20 then
      raise exception 'every column needs a name and 1 to 20 people' using errcode = '22023';
    end if;
  end loop;
  foreach u in array coalesce(p_pool, '{}') loop
    if not exists (select 1 from public.group_members m where m.group_id = p_group and m.user_id = u and m.status = 'ACTIVE') then
      raise exception 'every person must be an active member of the group' using errcode = '22023';
    end if;
  end loop;
end;
$$;
revoke all on function private.check_roster(text, text, smallint[], text[], jsonb, uuid[], uuid) from public, anon, authenticated;

create function public.create_roster(
  p_group uuid, p_name text, p_row_kind text, p_days smallint[], p_row_names text[], p_columns jsonb,
  p_pool uuid[] default '{}'
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'MANAGE_TABLES');
  rid uuid;
begin
  perform private.check_roster(p_name, p_row_kind, p_days, p_row_names, p_columns, p_pool, p_group);
  insert into public.rosters (group_id, name, row_kind, days, row_names, columns, pool, created_by)
  values (p_group, btrim(p_name), p_row_kind,
          case when p_row_kind = 'CUSTOM' then '{1,2,3,4,5,6,7}'::smallint[]
               else (select array_agg(distinct d order by d) from unnest(p_days) d) end,
          case when p_row_kind = 'CUSTOM' then array(select btrim(x) from unnest(p_row_names) x) else '{}'::text[] end,
          p_columns, coalesce(p_pool, '{}'), me)
  returning id into rid;
  perform private.write_audit(p_group, me, 'roster.created', 'roster', rid, null,
    jsonb_build_object('name', btrim(p_name), 'rows', p_row_kind));
  return rid;
end;
$$;
revoke all on function public.create_roster(uuid, text, text, smallint[], text[], jsonb, uuid[]) from public, anon;
grant execute on function public.create_roster(uuid, text, text, smallint[], text[], jsonb, uuid[]) to authenticated;

create function public.update_roster(
  p_roster uuid, p_name text, p_row_kind text, p_days smallint[], p_row_names text[], p_columns jsonb,
  p_pool uuid[] default '{}'
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  perform private.check_roster(p_name, p_row_kind, p_days, p_row_names, p_columns, p_pool, ro.group_id);
  if p_row_kind <> ro.row_kind and exists (select 1 from public.roster_sheets s where s.roster_id = p_roster) then
    raise exception 'the kind of rows cannot change once a sheet is saved; make a new table' using errcode = 'P0001';
  end if;
  update public.rosters
     set name = btrim(p_name), row_kind = p_row_kind,
         days = case when p_row_kind = 'CUSTOM' then '{1,2,3,4,5,6,7}'::smallint[]
                     else (select array_agg(distinct d order by d) from unnest(p_days) d) end,
         row_names = case when p_row_kind = 'CUSTOM' then array(select btrim(x) from unnest(p_row_names) x)
                          else '{}'::text[] end,
         columns = p_columns, pool = coalesce(p_pool, '{}'), updated_at = now()
   where id = p_roster;
  perform private.write_audit(ro.group_id, me, 'roster.updated', 'roster', p_roster, null,
    jsonb_build_object('name', btrim(p_name)));
end;
$$;
revoke all on function public.update_roster(uuid, text, text, smallint[], text[], jsonb, uuid[]) from public, anon;
grant execute on function public.update_roster(uuid, text, text, smallint[], text[], jsonb, uuid[]) to authenticated;

create function public.delete_roster(p_roster uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  delete from public.rosters where id = p_roster;
  perform private.write_audit(ro.group_id, me, 'roster.deleted', 'roster', p_roster, jsonb_build_object('name', ro.name), null);
end;
$$;
revoke all on function public.delete_roster(uuid) from public, anon;
grant execute on function public.delete_roster(uuid) to authenticated;

-- The tables of a group. Everybody sees them; members see only the sheets that were shared.
create function public.list_rosters(p_group uuid)
returns table (
  id uuid, name text, row_kind text, days smallint[], row_names text[], columns jsonb, pool uuid[],
  can_edit boolean, last_shared_start date, last_shared_end date, sheets integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
  editor boolean := private.has_permission(p_group, me, 'MANAGE_TABLES');
begin
  return query
    select r.id, r.name, r.row_kind, r.days, r.row_names, r.columns, r.pool, editor,
           l.period_start, l.period_end,
           (select count(*)::integer from public.roster_sheets s
             where s.roster_id = r.id and (editor or s.status = 'SHARED'))
      from public.rosters r
      left join lateral (
        select s.period_start, s.period_end from public.roster_sheets s
         where s.roster_id = r.id and s.status = 'SHARED'
         order by s.period_start desc limit 1) l on true
     where r.group_id = p_group
     order by r.name;
end;
$$;
revoke all on function public.list_rosters(uuid) from public, anon;
grant execute on function public.list_rosters(uuid) to authenticated;

-- The saved sheets of a table, newest first (members: the shared ones).
create function public.list_roster_sheets(p_roster uuid)
returns table (period_start date, period_end date, status text, saved_at timestamptz, shared_at timestamptz, filled integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  editor boolean;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_member(ro.group_id);
  editor := private.has_permission(ro.group_id, me, 'MANAGE_TABLES');
  return query
    select s.period_start, s.period_end, s.status, s.saved_at, s.shared_at,
           (select coalesce(sum(jsonb_array_length(e.value)), 0)::integer from jsonb_each(s.cells) e)
      from public.roster_sheets s
     where s.roster_id = p_roster and (editor or s.status = 'SHARED')
     order by s.period_start desc;
end;
$$;
revoke all on function public.list_roster_sheets(uuid) from public, anon;
grant execute on function public.list_roster_sheets(uuid) to authenticated;

-- One sheet of a table: its rows, who is in each place, and the names of the group's members.
create function public.get_roster_sheet(p_roster uuid, p_start date, p_end date default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  editor boolean;
  v_start date;
  v_end date;
  s public.roster_sheets;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_member(ro.group_id);
  editor := private.has_permission(ro.group_id, me, 'MANAGE_TABLES');
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro, p_start, p_end) p;
  select * into s from public.roster_sheets x where x.roster_id = p_roster and x.period_start = v_start;
  if not editor and coalesce(s.status, 'DRAFT') <> 'SHARED' then
    s := null; -- a sheet that is not shared is not shown to members
  end if;
  return jsonb_build_object(
    'roster_id', ro.id, 'name', ro.name, 'row_kind', ro.row_kind, 'columns', ro.columns,
    'pool', to_jsonb(ro.pool), 'period_start', v_start, 'period_end', v_end,
    'rows', coalesce((select jsonb_agg(jsonb_build_object('key', r.key, 'label', r.label, 'date', r.on_date) order by r.ord)
                        from private.sheet_rows(ro, v_start, v_end) r), '[]'::jsonb),
    'status', coalesce(s.status, 'NEW'), 'can_edit', editor,
    'cells', coalesce(s.cells, '{}'::jsonb),
    'names', coalesce((select jsonb_object_agg(p.id::text, p.display_name)
                         from public.group_members m join public.profiles p on p.id = m.user_id
                        where m.group_id = ro.group_id), '{}'::jsonb));
end;
$$;
revoke all on function public.get_roster_sheet(uuid, date, date) from public, anon;
grant execute on function public.get_roster_sheet(uuid, date, date) to authenticated;

create function public.save_roster_sheet(p_roster uuid, p_start date, p_end date, p_cells jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  v_start date;
  v_end date;
  keys text[];
  k text;
  v jsonb;
  c integer;
  u text;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro, p_start, p_end) p;
  if p_cells is null or jsonb_typeof(p_cells) <> 'object' then
    raise exception 'the table is not valid' using errcode = '22023';
  end if;
  keys := array(select r.key from private.sheet_rows(ro, v_start, v_end) r);
  for k, v in select * from jsonb_each(p_cells) loop
    if k !~ '^[0-9-]+\|[0-9]+$' or not (split_part(k, '|', 1) = any (keys)) then
      raise exception 'the table is not valid' using errcode = '22023';
    end if;
    c := split_part(k, '|', 2)::integer;
    if c >= jsonb_array_length(ro.columns) or jsonb_typeof(v) <> 'array' then
      raise exception 'the table is not valid' using errcode = '22023';
    end if;
    if jsonb_array_length(v) > ((ro.columns -> c) ->> 'people')::integer then
      raise exception 'too many people in %', (ro.columns -> c) ->> 'name' using errcode = '22023';
    end if;
    for u in select * from jsonb_array_elements_text(v) loop
      if not exists (select 1 from public.group_members m
                      where m.group_id = ro.group_id and m.user_id::text = u and m.status = 'ACTIVE') then
        raise exception 'every person must be an active member of the group' using errcode = '22023';
      end if;
    end loop;
  end loop;
  insert into public.roster_sheets (roster_id, period_start, period_end, cells, saved_by, saved_at)
  values (p_roster, v_start, v_end, p_cells, me, now())
  on conflict (roster_id, period_start) do update
    set period_end = excluded.period_end, cells = excluded.cells, saved_by = me, saved_at = now();
end;
$$;
revoke all on function public.save_roster_sheet(uuid, date, date, jsonb) from public, anon;
grant execute on function public.save_roster_sheet(uuid, date, date, jsonb) to authenticated;

-- A fair, random filling (nothing is saved): for each row and column, the people placed least on this
-- sheet and on the four sheets before come first, ties are drawn at random; nobody twice in a row, and
-- nobody who is away that day.
create function public.auto_fill_roster_sheet(p_roster uuid, p_start date, p_end date default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  v_start date;
  v_end date;
  tz text;
  earlier jsonb := '{}'::jsonb;
  this_sheet jsonb := '{}'::jsonb;
  result jsonb := '{}'::jsonb;
  r record;
  c integer;
  people integer;
  used uuid[];
  picked uuid[];
  u uuid;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  perform private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro, p_start, p_end) p;
  select timezone into tz from public.groups where id = ro.group_id;
  select coalesce(jsonb_object_agg(x.uid, x.n), '{}'::jsonb) into earlier
    from (select v.uid, count(*) as n
            from (select s.cells from public.roster_sheets s
                   where s.roster_id = p_roster and s.period_start < v_start
                   order by s.period_start desc limit 4) w,
                 jsonb_each(w.cells) e, jsonb_array_elements_text(e.value) as v(uid)
           group by v.uid) x;
  for r in select * from private.sheet_rows(ro, v_start, v_end) order by 1 loop
    used := '{}';
    for c in 0 .. jsonb_array_length(ro.columns) - 1 loop
      people := ((ro.columns -> c) ->> 'people')::integer;
      select coalesce(array_agg(q.user_id), '{}') into picked
        from (
          select m.user_id
            from public.group_members m
           where m.group_id = ro.group_id and m.status = 'ACTIVE'
             and (cardinality(ro.pool) = 0 or m.user_id = any (ro.pool))
             and not (m.user_id = any (used))
             and (r.on_date is null or not private.is_off_on(m.user_id, r.on_date, tz))
           order by coalesce((this_sheet ->> m.user_id::text)::integer, 0),
                    coalesce((earlier ->> m.user_id::text)::integer, 0),
                    random()
           limit people
        ) q;
      result := jsonb_set(result, array[r.key || '|' || c::text], to_jsonb(picked));
      used := used || picked;
      foreach u in array picked loop
        this_sheet := jsonb_set(this_sheet, array[u::text], to_jsonb(coalesce((this_sheet ->> u::text)::integer, 0) + 1));
      end loop;
    end loop;
  end loop;
  return result;
end;
$$;
revoke all on function public.auto_fill_roster_sheet(uuid, date, date) from public, anon;
grant execute on function public.auto_fill_roster_sheet(uuid, date, date) to authenticated;

-- Reuse a past sheet (nothing is saved): the people of its rows go to the same rows of the new sheet,
-- row by row in order. People who left the group or the table, or are away that day, are left out.
create function public.copy_roster_sheet(p_roster uuid, p_from date, p_start date, p_end date default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  src public.roster_sheets;
  v_start date;
  v_end date;
  tz text;
  result jsonb := '{}'::jsonb;
  pair record;
  c integer;
  kept uuid[];
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  perform private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select * into src from public.roster_sheets s where s.roster_id = p_roster and s.period_start = p_from;
  if not found then
    raise exception 'there is no saved sheet for that period' using errcode = 'P0001';
  end if;
  select p.ps, p.pe into v_start, v_end from private.sheet_period(ro, p_start, p_end) p;
  select timezone into tz from public.groups where id = ro.group_id;
  for pair in
    select a.key as from_key, b.key as to_key, b.on_date
      from private.sheet_rows(ro, src.period_start, src.period_end) a
      join private.sheet_rows(ro, v_start, v_end) b on b.ord = a.ord
  loop
    for c in 0 .. jsonb_array_length(ro.columns) - 1 loop
      kept := array(
        select x.uid::uuid
          from jsonb_array_elements_text(coalesce(src.cells -> (pair.from_key || '|' || c::text), '[]'::jsonb))
               with ordinality as x(uid, n)
         where exists (select 1 from public.group_members m
                        where m.group_id = ro.group_id and m.user_id::text = x.uid and m.status = 'ACTIVE')
           and (cardinality(ro.pool) = 0 or x.uid::uuid = any (ro.pool))
           and (pair.on_date is null or not private.is_off_on(x.uid::uuid, pair.on_date, tz))
         order by x.n
         limit ((ro.columns -> c) ->> 'people')::integer);
      if cardinality(kept) > 0 then
        result := jsonb_set(result, array[pair.to_key || '|' || c::text], to_jsonb(kept));
      end if;
    end loop;
  end loop;
  return result;
end;
$$;
revoke all on function public.copy_roster_sheet(uuid, date, date, date) from public, anon;
grant execute on function public.copy_roster_sheet(uuid, date, date, date) to authenticated;

-- Share a saved sheet: a table in the group chat, a notification to each person placed, or both.
create function public.share_roster_sheet(p_roster uuid, p_start date, p_group boolean, p_people boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  s public.roster_sheets;
  rws jsonb := '[]'::jsonb;
  cols jsonb;
  row_ jsonb;
  r record;
  c integer;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select * into s from public.roster_sheets x
   where x.roster_id = p_roster
     and x.period_start = case when ro.row_kind = 'WEEKDAYS' then private.monday_of(p_start) else p_start end;
  if not found then
    raise exception 'save the sheet before sharing it' using errcode = 'P0001';
  end if;
  if not coalesce(p_group, false) and not coalesce(p_people, false) then
    raise exception 'choose the group, the people, or both' using errcode = '22023';
  end if;
  update public.roster_sheets set status = 'SHARED', shared_at = now()
   where roster_id = p_roster and period_start = s.period_start;
  if coalesce(p_group, false) then
    cols := jsonb_build_array(case when ro.row_kind = 'CUSTOM' then '' else 'Day' end);
    for c in 0 .. jsonb_array_length(ro.columns) - 1 loop
      cols := cols || jsonb_build_array((ro.columns -> c) ->> 'name');
    end loop;
    for r in select * from private.sheet_rows(ro, s.period_start, s.period_end) order by 1 loop
      row_ := jsonb_build_array(r.label);
      for c in 0 .. jsonb_array_length(ro.columns) - 1 loop
        row_ := row_ || jsonb_build_array(coalesce((
          select string_agg(p.display_name, ', ' order by p.display_name)
            from jsonb_array_elements_text(coalesce(s.cells -> (r.key || '|' || c::text), '[]'::jsonb)) as x(uid)
            join public.profiles p on p.id::text = x.uid), '—'));
      end loop;
      rws := rws || jsonb_build_array(row_);
    end loop;
    perform private.post_table(ro.group_id, ro.name,
      case when ro.row_kind = 'WEEKDAYS' then 'Week of ' || to_char(s.period_start, 'DD Mon YYYY')
           else to_char(s.period_start, 'DD Mon') || ' – ' || to_char(s.period_end, 'DD Mon YYYY') end,
      cols, rws, 'Shared by ' || coalesce((select display_name from public.profiles where id = me), ''));
  end if;
  if coalesce(p_people, false) then
    for r in
      select x.uid::uuid as uid,
             coalesce(array_agg(distinct w.on_date) filter (where w.on_date is not null), '{}') as dates,
             coalesce(array_agg(distinct w.label || ' · ' || ((ro.columns -> split_part(e.key, '|', 2)::integer) ->> 'name'))
                        filter (where w.on_date is null), '{}') as places
        from jsonb_each(s.cells) e
        cross join jsonb_array_elements_text(e.value) as x(uid)
        join private.sheet_rows(ro, s.period_start, s.period_end) w on w.key = split_part(e.key, '|', 1)
       where x.uid <> me::text
       group by x.uid
    loop
      perform private.notify(r.uid, 'roster_shared', jsonb_build_object(
        'roster', ro.name, 'roster_id', ro.id, 'group_id', ro.group_id,
        'period_start', s.period_start, 'period_end', s.period_end,
        'dates', to_jsonb(r.dates), 'places', to_jsonb(r.places)));
    end loop;
  end if;
  perform private.write_audit(ro.group_id, me, 'roster.shared', 'roster', p_roster, null,
    jsonb_build_object('period_start', s.period_start, 'group', coalesce(p_group, false), 'people', coalesce(p_people, false)));
end;
$$;
revoke all on function public.share_roster_sheet(uuid, date, boolean, boolean) from public, anon;
grant execute on function public.share_roster_sheet(uuid, date, boolean, boolean) to authenticated;

-- ===========================================================================
-- "Needs your attention" counts the requests this person may confirm (not only handlers).
-- ===========================================================================
create or replace function public.my_attention()
returns table (kind text, group_id uuid, group_name text, item_count integer, first_date date)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  return query
  with mine as (
    select g.id, g.name, g.timezone, (now() at time zone g.timezone)::date as today
      from public.groups g
      join public.group_members m on m.group_id = g.id and m.user_id = me and m.status = 'ACTIVE'
  )
  select x.kind, x.group_id, x.group_name, x.n::integer, x.first_date
    from (
      select 'join_requests' as kind, g.id as group_id, g.name as group_name, count(*) as n,
             null::date as first_date, 1 as rank
        from mine g join public.invitations i on i.group_id = g.id
       where i.type = 'LINK_REQUEST' and i.status = 'PENDING' and i.expires_at > now()
         and private.has_permission(g.id, me, 'MANAGE_MEMBERS')
       group by g.id, g.name
      union all
      select 'availability_requests', g.id, g.name, count(*), min(r.starts_on), 2
        from mine g join public.availability_requests r on r.group_id = g.id
       where (r.status = 'PENDING' or (r.status = 'APPROVED' and r.back_requested_at is not null))
         and private.can_decide_request(r, me)
       group by g.id, g.name
      union all
      select 'open_places', g.id, g.name, count(*), min(sl.slot_date), 3
        from mine g
        join public.schedules s on s.group_id = g.id and s.status = 'SHARED'
        join public.schedule_slots sl on sl.schedule_id = s.id
       where sl.needs_replacement and sl.slot_date >= g.today
         and private.has_permission(g.id, me, 'SCHEDULE')
       group by g.id, g.name
      union all
      select 'swaps_to_approve', g.id, g.name, count(*), null::date, 4
        from mine g join public.swap_requests w on w.group_id = g.id
       where w.status = 'PENDING_SCHEDULER'
         and private.has_permission(g.id, me, 'SCHEDULE')
       group by g.id, g.name
      union all
      select 'swaps_for_me', g.id, g.name, count(*), null::date, 5
        from mine g join public.swap_requests w on w.group_id = g.id
       where w.status = 'PENDING_TARGET' and w.target_id = me
       group by g.id, g.name
      union all
      select 'drafts_soon', g.id, g.name, count(*), min(s.start_date), 6
        from mine g join public.schedules s on s.group_id = g.id
       where s.status = 'DRAFT' and s.kind = 'GROUP'
         and s.start_date <= g.today + 7 and s.end_date >= g.today
         and private.has_permission(g.id, me, 'SCHEDULE')
       group by g.id, g.name
      union all
      select 'tasks_reassign', g.id, g.name, count(*), min(o.occ_date), 7
        from mine g join public.task_occurrences o on o.group_id = g.id
       where o.needs_reassign and o.status = 'PENDING' and o.occ_date >= g.today
         and private.has_permission(g.id, me, 'MANAGE_TASKS')
       group by g.id, g.name
      union all
      select 'tasks_unaccepted', g.id, g.name, count(*), min(o.occ_date), 8
        from mine g join public.task_occurrences o on o.group_id = g.id
       where o.sent_at is not null and o.accepted_at is null and o.status = 'PENDING'
         and o.occ_date >= g.today and o.assignee_id is distinct from me
         and private.has_permission(g.id, me, 'MANAGE_TASKS')
       group by g.id, g.name
      union all
      select 'my_tasks_to_accept', g.id, g.name, count(*), min(o.occ_date), 9
        from mine g join public.task_occurrences o on o.group_id = g.id
       where o.assignee_id = me and o.accepted_at is null and o.status = 'PENDING'
         and o.occ_date >= g.today
       group by g.id, g.name
    ) x
   order by x.rank, x.group_name;
end;
$$;
