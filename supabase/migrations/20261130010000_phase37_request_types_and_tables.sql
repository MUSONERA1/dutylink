-- Owner request (2026-11-30):
--   1. The group admin makes the kinds of request members can send (sick, break, leave, training ...)
--      and chooses, for each kind, the member(s) who confirm it.
--   2. Weekly tables: a table has the days of the week as rows and columns the admin names (for
--      example Kitchen, Gate, Cleaning), each with how many people. A week of the table is filled by
--      hand, or automatically and at random (fair: whoever was placed least goes first, nobody twice the
--      same day, nobody who is away), saved, and shared with the group (a table in the chat) and with
--      the people placed (a notification).
--   3. Making tables is a right the admin grants to a member or takes back.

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
-- 3. Rights the admin grants to one member (for now: making tables)
-- ===========================================================================
alter table public.roles drop constraint roles_permissions_check;
alter table public.roles add constraint roles_permissions_check check (permissions <@ array[
  'MANAGE_MEMBERS', 'MANAGE_ROLES', 'MANAGE_DUTIES', 'SCHEDULE', 'MANAGE_TASKS',
  'HANDLE_REQUESTS', 'VIEW_STATS', 'JOINT_SCHEDULE', 'MANAGE_GROUP_SETTINGS', 'MANAGE_TABLES'
]::text[]);

create or replace function private.all_permissions()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array['MANAGE_MEMBERS', 'MANAGE_ROLES', 'MANAGE_DUTIES', 'SCHEDULE', 'MANAGE_TASKS',
               'HANDLE_REQUESTS', 'VIEW_STATS', 'JOINT_SCHEDULE', 'MANAGE_GROUP_SETTINGS', 'MANAGE_TABLES']::text[];
$$;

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

-- What a person may do: everything for the admin; otherwise their role's responsibilities plus
-- what the admin granted to them personally.
create or replace function private.permissions_of(gid uuid, uid uuid)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when private.is_group_admin(gid, uid) then private.all_permissions()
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
  if p_permission not in ('MANAGE_TABLES') then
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
-- 2. Weekly tables
-- ===========================================================================
create table public.rosters (
  id         uuid primary key default gen_random_uuid(),
  group_id   uuid not null references public.groups (id) on delete cascade,
  name       text not null check (char_length(btrim(name)) between 1 and 60),
  -- the days of the week used, 1 = Monday ... 7 = Sunday
  days       smallint[] not null check (cardinality(days) between 1 and 7 and days <@ array[1,2,3,4,5,6,7]::smallint[]),
  -- [{"name": "Kitchen", "people": 2}, ...]
  columns    jsonb not null,
  -- who may be placed; empty = every active member
  pool       uuid[] not null default '{}',
  created_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index rosters_group on public.rosters (group_id);

create table public.roster_weeks (
  roster_id  uuid not null references public.rosters (id) on delete cascade,
  week_start date not null check (extract(isodow from week_start) = 1),
  -- {"<day 1-7>|<column index>": ["<user id>", ...]}
  cells      jsonb not null default '{}'::jsonb,
  status     text not null default 'DRAFT' check (status in ('DRAFT', 'SHARED')),
  saved_by   uuid references public.profiles (id),
  saved_at   timestamptz,
  shared_at  timestamptz,
  primary key (roster_id, week_start)
);
alter table public.rosters enable row level security;
alter table public.roster_weeks enable row level security;
revoke all on public.rosters, public.roster_weeks from anon, authenticated;

create function private.monday_of(d date)
returns date
language sql
immutable
set search_path = ''
as $$
  select d - (extract(isodow from d)::integer - 1);
$$;
revoke all on function private.monday_of(date) from public, anon, authenticated;

create function private.check_roster(p_name text, p_days smallint[], p_columns jsonb, p_pool uuid[], p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  c jsonb;
  u uuid;
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 60 then
    raise exception 'the name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if p_days is null or cardinality(p_days) not between 1 and 7 or not (p_days <@ array[1,2,3,4,5,6,7]::smallint[]) then
    raise exception 'choose at least one day of the week' using errcode = '22023';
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
revoke all on function private.check_roster(text, smallint[], jsonb, uuid[], uuid) from public, anon, authenticated;

create function public.create_roster(p_group uuid, p_name text, p_days smallint[], p_columns jsonb, p_pool uuid[] default '{}')
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'MANAGE_TABLES');
  rid uuid;
begin
  perform private.check_roster(p_name, p_days, p_columns, p_pool, p_group);
  insert into public.rosters (group_id, name, days, columns, pool, created_by)
  values (p_group, btrim(p_name), (select array_agg(distinct d order by d) from unnest(p_days) d), p_columns,
          coalesce(p_pool, '{}'), me)
  returning id into rid;
  perform private.write_audit(p_group, me, 'roster.created', 'roster', rid, null, jsonb_build_object('name', btrim(p_name)));
  return rid;
end;
$$;
revoke all on function public.create_roster(uuid, text, smallint[], jsonb, uuid[]) from public, anon;
grant execute on function public.create_roster(uuid, text, smallint[], jsonb, uuid[]) to authenticated;

create function public.update_roster(p_roster uuid, p_name text, p_days smallint[], p_columns jsonb, p_pool uuid[] default '{}')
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
  perform private.check_roster(p_name, p_days, p_columns, p_pool, ro.group_id);
  update public.rosters
     set name = btrim(p_name), days = (select array_agg(distinct d order by d) from unnest(p_days) d),
         columns = p_columns, pool = coalesce(p_pool, '{}'), updated_at = now()
   where id = p_roster;
end;
$$;
revoke all on function public.update_roster(uuid, text, smallint[], jsonb, uuid[]) from public, anon;
grant execute on function public.update_roster(uuid, text, smallint[], jsonb, uuid[]) to authenticated;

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

-- The tables of a group. Everybody sees them; only the weeks that were shared show to members.
create function public.list_rosters(p_group uuid)
returns table (
  id uuid, name text, days smallint[], columns jsonb, pool uuid[], can_edit boolean, last_shared_week date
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
    select r.id, r.name, r.days, r.columns, r.pool, editor,
           (select max(w.week_start) from public.roster_weeks w where w.roster_id = r.id and w.status = 'SHARED')
      from public.rosters r
     where r.group_id = p_group
     order by r.name;
end;
$$;
revoke all on function public.list_rosters(uuid) from public, anon;
grant execute on function public.list_rosters(uuid) to authenticated;

-- One week of a table, with the names of the people in each place.
create function public.get_roster_week(p_roster uuid, p_week date)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  ws date := private.monday_of(p_week);
  w public.roster_weeks;
  editor boolean;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_member(ro.group_id);
  editor := private.has_permission(ro.group_id, me, 'MANAGE_TABLES');
  select * into w from public.roster_weeks where roster_id = p_roster and week_start = ws;
  if not editor and coalesce(w.status, 'DRAFT') <> 'SHARED' then
    w := null; -- a week that is not shared is not shown to members
  end if;
  return jsonb_build_object(
    'roster_id', ro.id, 'name', ro.name, 'days', to_jsonb(ro.days), 'columns', ro.columns,
    'pool', to_jsonb(ro.pool), 'week_start', ws, 'status', coalesce(w.status, 'NEW'), 'can_edit', editor,
    'cells', coalesce(w.cells, '{}'::jsonb),
    'names', coalesce((select jsonb_object_agg(p.id::text, p.display_name)
                         from public.group_members m join public.profiles p on p.id = m.user_id
                        where m.group_id = ro.group_id), '{}'::jsonb));
end;
$$;
revoke all on function public.get_roster_week(uuid, date) from public, anon;
grant execute on function public.get_roster_week(uuid, date) to authenticated;

create function public.save_roster_week(p_roster uuid, p_week date, p_cells jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  ws date := private.monday_of(p_week);
  k text;
  v jsonb;
  d integer;
  c integer;
  u text;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  if jsonb_typeof(p_cells) <> 'object' then
    raise exception 'the table is not valid' using errcode = '22023';
  end if;
  for k, v in select * from jsonb_each(p_cells) loop
    if k !~ '^[1-7]\|[0-9]+$' then
      raise exception 'the table is not valid' using errcode = '22023';
    end if;
    d := split_part(k, '|', 1)::integer;
    c := split_part(k, '|', 2)::integer;
    if not (d = any (ro.days)) or c >= jsonb_array_length(ro.columns) or jsonb_typeof(v) <> 'array' then
      raise exception 'the table is not valid' using errcode = '22023';
    end if;
    if jsonb_array_length(v) > ((ro.columns -> c) ->> 'people')::integer then
      raise exception 'too many people in % on day %', (ro.columns -> c) ->> 'name', d using errcode = '22023';
    end if;
    for u in select * from jsonb_array_elements_text(v) loop
      if not exists (select 1 from public.group_members m where m.group_id = ro.group_id and m.user_id = u::uuid and m.status = 'ACTIVE') then
        raise exception 'every person must be an active member of the group' using errcode = '22023';
      end if;
    end loop;
  end loop;
  insert into public.roster_weeks (roster_id, week_start, cells, saved_by, saved_at)
  values (p_roster, ws, p_cells, me, now())
  on conflict (roster_id, week_start) do update set cells = excluded.cells, saved_by = me, saved_at = now();
end;
$$;
revoke all on function public.save_roster_week(uuid, date, jsonb) from public, anon;
grant execute on function public.save_roster_week(uuid, date, jsonb) to authenticated;

-- A fair, random filling for a week (nothing is saved): for each day and column, the people placed
-- least this week and in the four weeks before come first, ties are drawn at random; nobody is placed
-- twice on the same day, and nobody who is away that day.
create function public.auto_fill_roster_week(p_roster uuid, p_week date)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  ws date := private.monday_of(p_week);
  tz text;
  earlier jsonb := '{}'::jsonb;
  this_week jsonb := '{}'::jsonb;
  result jsonb := '{}'::jsonb;
  d smallint;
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
  select timezone into tz from public.groups where id = ro.group_id;
  select coalesce(jsonb_object_agg(x.uid, x.n), '{}'::jsonb) into earlier
    from (select v.uid, count(*) as n
            from public.roster_weeks w, jsonb_each(w.cells) e, jsonb_array_elements_text(e.value) as v(uid)
           where w.roster_id = p_roster and w.week_start between ws - 28 and ws - 7
           group by v.uid) x;
  foreach d in array ro.days loop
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
             and not private.is_off_on(m.user_id, ws + d - 1, tz)
           order by coalesce((this_week ->> m.user_id::text)::integer, 0),
                    coalesce((earlier ->> m.user_id::text)::integer, 0),
                    random()
           limit people
        ) q;
      result := jsonb_set(result, array[d::text || '|' || c::text], to_jsonb(picked));
      used := used || picked;
      foreach u in array picked loop
        this_week := jsonb_set(this_week, array[u::text], to_jsonb(coalesce((this_week ->> u::text)::integer, 0) + 1));
      end loop;
    end loop;
  end loop;
  return result;
end;
$$;
revoke all on function public.auto_fill_roster_week(uuid, date) from public, anon;
grant execute on function public.auto_fill_roster_week(uuid, date) to authenticated;

-- Shares a saved week: a table in the group chat, a notification to each person placed, or both.
create function public.share_roster_week(p_roster uuid, p_week date, p_group boolean, p_people boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ro public.rosters;
  me uuid;
  ws date := private.monday_of(p_week);
  w public.roster_weeks;
  rws jsonb := '[]'::jsonb;
  cols jsonb := '["Day"]'::jsonb;
  row_ jsonb;
  d smallint;
  c integer;
  r record;
begin
  select * into ro from public.rosters where id = p_roster;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(ro.group_id, 'MANAGE_TABLES');
  select * into w from public.roster_weeks where roster_id = p_roster and week_start = ws;
  if not found then
    raise exception 'save the week before sharing it' using errcode = 'P0001';
  end if;
  if not coalesce(p_group, false) and not coalesce(p_people, false) then
    raise exception 'choose the group, the people, or both' using errcode = '22023';
  end if;
  update public.roster_weeks set status = 'SHARED', shared_at = now() where roster_id = p_roster and week_start = ws;
  if coalesce(p_group, false) then
    for c in 0 .. jsonb_array_length(ro.columns) - 1 loop
      cols := cols || jsonb_build_array((ro.columns -> c) ->> 'name');
    end loop;
    foreach d in array ro.days loop
      row_ := jsonb_build_array(to_char(ws + d - 1, 'Dy DD Mon'));
      for c in 0 .. jsonb_array_length(ro.columns) - 1 loop
        row_ := row_ || jsonb_build_array(coalesce((
          select string_agg(p.display_name, ', ' order by p.display_name)
            from jsonb_array_elements_text(coalesce(w.cells -> (d::text || '|' || c::text), '[]'::jsonb)) as x(uid)
            join public.profiles p on p.id = x.uid::uuid), '—'));
      end loop;
      rws := rws || jsonb_build_array(row_);
    end loop;
    perform private.post_table(ro.group_id, ro.name, 'Week of ' || to_char(ws, 'DD Mon YYYY'), cols, rws,
      'Shared by ' || coalesce((select display_name from public.profiles where id = me), ''));
  end if;
  if coalesce(p_people, false) then
    for r in
      select x.uid::uuid as uid,
             array_agg(distinct ws + split_part(e.key, '|', 1)::integer - 1) as dates
        from jsonb_each(w.cells) e, jsonb_array_elements_text(e.value) as x(uid)
       where x.uid::uuid <> me
       group by x.uid
    loop
      perform private.notify(r.uid, 'roster_shared', jsonb_build_object(
        'roster', ro.name, 'roster_id', ro.id, 'group_id', ro.group_id, 'week_start', ws, 'dates', to_jsonb(r.dates)));
    end loop;
  end if;
  perform private.write_audit(ro.group_id, me, 'roster.shared', 'roster', p_roster, null,
    jsonb_build_object('week', ws, 'group', coalesce(p_group, false), 'people', coalesce(p_people, false)));
end;
$$;
revoke all on function public.share_roster_week(uuid, date, boolean, boolean) from public, anon;
grant execute on function public.share_roster_week(uuid, date, boolean, boolean) to authenticated;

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
