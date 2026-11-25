-- Phase 13: joint scheduling by code, inside one community.
--
-- Owner rules (docs/DECISIONS.md): the host group's scheduler chooses to share a schedule built from
-- its saved duty with a code. Schedulers (JOINT_SCHEDULE) of other groups of the SAME community enter
-- the code and join. There are no quotas: every group fills open slots by hand with its own members,
-- one slot, several or a whole post, until each slot is full. Slots filled by another group are
-- read-only. Conflicts are checked across all groups. Every group marks Ready, the host Finalizes, then
-- each scheduler shares the schedule to their own group; members of a group see it only after their
-- own group shared it, with names, ranks and group names but never phone numbers.
-- ===========================================================================

alter table public.schedules
  add column joint_code        text unique,
  add column code_expires_at   timestamptz,
  add column require_approval  boolean not null default false,
  add column joint_stage       text check (joint_stage in ('COLLECTING', 'FINALIZED'));

create table public.joint_participants (
  schedule_id uuid not null references public.schedules (id) on delete cascade,
  group_id    uuid not null references public.groups (id) on delete cascade,
  status      text not null default 'JOINED' check (status in ('JOINED', 'PENDING')),
  is_host     boolean not null default false,
  ready       boolean not null default false,
  joined_at   timestamptz not null default now(),
  joined_by   uuid references public.profiles (id),
  shared_at   timestamptz,
  primary key (schedule_id, group_id)
);
create index joint_participants_group on public.joint_participants (group_id);

-- Wrong codes are counted per person so codes cannot be guessed (10 an hour).
create table public.joint_code_attempts (
  user_id uuid not null references public.profiles (id) on delete cascade,
  at      timestamptz not null default now()
);
create index joint_code_attempts_user on public.joint_code_attempts (user_id, at);

alter table public.joint_participants enable row level security;
alter table public.joint_code_attempts enable row level security;
revoke all on public.joint_participants, public.joint_code_attempts from anon, authenticated;

-- ---------------------------------------------------------------------------
-- Who may see a schedule
-- ---------------------------------------------------------------------------
create function private.can_view_schedule(p_schedule uuid, p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.schedules s
     where s.id = p_schedule and p_user is not null and (
       (s.kind = 'GROUP'
        and private.is_member(s.group_id, p_user)
        and (s.status <> 'DRAFT' or private.has_permission(s.group_id, p_user, 'SCHEDULE')))
       or
       (s.kind = 'JOINT' and (
          private.has_permission(s.group_id, p_user, 'SCHEDULE')
          or exists (select 1 from public.joint_participants p
                      where p.schedule_id = s.id and p.status = 'JOINED'
                        and private.has_permission(p.group_id, p_user, 'JOINT_SCHEDULE'))
          or exists (select 1 from public.joint_participants p
                      where p.schedule_id = s.id and p.shared_at is not null
                        and private.is_member(p.group_id, p_user))
       ))
     )
  );
$$;

create function private.me_can_view_schedule(p_schedule uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.can_view_schedule(p_schedule, (select auth.uid()));
$$;
grant execute on function private.me_can_view_schedule(uuid) to authenticated;
revoke all on function private.can_view_schedule(uuid, uuid) from public, anon, authenticated;

drop policy "schedules: members read shared, schedulers read drafts" on public.schedules;
create policy "schedules: who may see them" on public.schedules for select to authenticated
  using (private.me_can_view_schedule(id));

-- The groups of the caller that take part in a joint schedule and where they may schedule.
create function private.my_joint_groups(p_schedule uuid, p_user uuid)
returns uuid[]
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(array_agg(p.group_id order by p.is_host desc, p.group_id), '{}')
    from public.joint_participants p
   where p.schedule_id = p_schedule and p.status = 'JOINED'
     and private.has_permission(p.group_id, p_user, 'JOINT_SCHEDULE');
$$;
revoke all on function private.my_joint_groups(uuid, uuid) from public, anon, authenticated;

-- No global "one editor" lock for joint schedules: several groups fill slots at the same time and the
-- database guarantees that a slot is filled once.
create or replace function private.take_lock(p_schedule uuid, p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  holder text;
begin
  if exists (select 1 from public.schedules where id = p_schedule and kind = 'JOINT') then
    return;
  end if;
  update public.schedules
     set locked_by = p_user, locked_at = now()
   where id = p_schedule
     and (locked_by is null or locked_by = p_user or locked_at < now() - interval '15 minutes');
  if not found then
    select p.display_name into holder
      from public.schedules s join public.profiles p on p.id = s.locked_by
     where s.id = p_schedule;
    raise exception 'being edited by %', coalesce(holder, 'another scheduler') using errcode = 'P0001';
  end if;
end;
$$;

create or replace function public.acquire_schedule_lock(p_schedule uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid := auth.uid();
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found or me is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if sch.kind = 'JOINT' then
    if cardinality(private.my_joint_groups(p_schedule, me)) = 0 then
      raise exception 'forbidden' using errcode = '42501';
    end if;
    return;
  end if;
  perform private.require_permission(sch.group_id, 'SCHEDULE');
  if sch.status <> 'DRAFT' then
    raise exception 'only drafts can be edited' using errcode = '22023';
  end if;
  perform private.take_lock(p_schedule, me);
end;
$$;

create or replace function public.release_schedule_lock(p_schedule uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid := auth.uid();
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found or me is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if sch.kind = 'JOINT' then
    return;
  end if;
  perform private.require_permission(sch.group_id, 'SCHEDULE');
  if sch.locked_by = me or exists (select 1 from public.groups g where g.id = sch.group_id and g.admin_user_id = me) then
    update public.schedules set locked_by = null, locked_at = null where id = p_schedule;
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Codes like MRT-4827 (no look-alike characters: no O, 0, I or 1)
-- ---------------------------------------------------------------------------
create function private.new_joint_code()
returns text
language plpgsql
volatile
set search_path = ''
as $$
declare
  letters constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  digits constant text := '23456789';
  code text;
  i integer;
begin
  loop
    code := '';
    for i in 1..3 loop
      code := code || substr(letters, 1 + floor(random() * length(letters))::integer, 1);
    end loop;
    code := code || '-';
    for i in 1..4 loop
      code := code || substr(digits, 1 + floor(random() * length(digits))::integer, 1);
    end loop;
    exit when not exists (select 1 from public.schedules where joint_code = code);
  end loop;
  return code;
end;
$$;
revoke all on function private.new_joint_code() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Start sharing a draft with other groups of the community (the host)
-- ---------------------------------------------------------------------------
create function public.enable_joint(p_schedule uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
  code text;
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'JOINT_SCHEDULE');
  perform private.require_permission(sch.group_id, 'SCHEDULE');
  if sch.kind <> 'GROUP' or sch.status <> 'DRAFT' then
    raise exception 'only a draft that is not shared yet can be shared with a code' using errcode = '22023';
  end if;
  if not exists (select 1 from public.groups g where g.id = sch.group_id and g.community_id is not null) then
    raise exception 'only groups that belong to a community can share a schedule with a code' using errcode = '22023';
  end if;
  code := private.new_joint_code();
  update public.schedules
     set kind = 'JOINT', joint_code = code, joint_stage = 'COLLECTING', locked_by = null, locked_at = null,
         code_expires_at = now() + interval '30 days'
   where id = p_schedule;
  insert into public.joint_participants (schedule_id, group_id, is_host, joined_by)
  values (p_schedule, sch.group_id, true, me);
  perform private.write_audit(sch.group_id, me, 'joint.enabled', 'schedule', p_schedule, null,
    jsonb_build_object('name', sch.name));
  return code;
end;
$$;

create function public.set_joint_options(p_schedule uuid, p_expires_at timestamptz, p_require_approval boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
begin
  select * into sch from public.schedules where id = p_schedule and kind = 'JOINT';
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'JOINT_SCHEDULE');
  update public.schedules
     set code_expires_at = p_expires_at, require_approval = coalesce(p_require_approval, false)
   where id = p_schedule;
  perform private.write_audit(sch.group_id, me, 'joint.options', 'schedule', p_schedule, null,
    jsonb_build_object('expires_at', p_expires_at, 'require_approval', p_require_approval));
end;
$$;

create function public.regenerate_joint_code(p_schedule uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
  code text;
begin
  select * into sch from public.schedules where id = p_schedule and kind = 'JOINT';
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'JOINT_SCHEDULE');
  if sch.joint_stage <> 'COLLECTING' then
    raise exception 'the joint schedule is finalized' using errcode = '22023';
  end if;
  code := private.new_joint_code();
  update public.schedules set joint_code = code where id = p_schedule;
  perform private.write_audit(sch.group_id, me, 'joint.code_regenerated', 'schedule', p_schedule, null, null);
  return code;
end;
$$;

-- ---------------------------------------------------------------------------
-- Join with a code (another group's scheduler, same community only)
-- ---------------------------------------------------------------------------
-- Finds the joint schedule for a code typed by someone for one of their groups. A code of another
-- community, a wrong, expired or finalized code and a group without a community all look the same:
-- not found. Wrong tries are counted (10 an hour).
create function private.find_joint_by_code(p_code text, p_group uuid, p_user uuid)
returns public.schedules
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  fails integer;
begin
  select count(*) into fails from public.joint_code_attempts
   where user_id = p_user and at > now() - interval '1 hour';
  if fails >= 10 then
    raise exception 'too many wrong codes; try again in an hour' using errcode = 'P0001';
  end if;
  select s.* into sch
    from public.schedules s
    join public.groups host on host.id = s.group_id
    join public.groups mine on mine.id = p_group
   where s.kind = 'JOINT' and s.joint_code = upper(btrim(coalesce(p_code, '')))
     and s.joint_stage = 'COLLECTING'
     and (s.code_expires_at is null or s.code_expires_at > now())
     and host.community_id is not null and host.community_id = mine.community_id
     and s.group_id <> p_group;
  if not found then
    insert into public.joint_code_attempts (user_id) values (p_user);
    return null;
  end if;
  return sch;
end;
$$;
revoke all on function private.find_joint_by_code(text, uuid, uuid) from public, anon, authenticated;

create function public.preview_joint_code(p_code text, p_group uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'JOINT_SCHEDULE');
  sch public.schedules;
begin
  sch := private.find_joint_by_code(p_code, p_group, me);
  if sch.id is null then
    return null;
  end if;
  return jsonb_build_object(
    'schedule_id', sch.id, 'name', sch.name,
    'host_group', (select g.name from public.groups g where g.id = sch.group_id),
    'start_date', sch.start_date, 'end_date', sch.end_date,
    'duties', (select coalesce(jsonb_agg(d.name order by d.name), '[]'::jsonb) from public.duties d where d.id = any (sch.duty_ids)),
    'posts', (select coalesce(jsonb_agg(distinct sl.post_name), '[]'::jsonb) from public.schedule_slots sl where sl.schedule_id = sch.id),
    'slot_count', (select count(*) from public.schedule_slots sl where sl.schedule_id = sch.id),
    'groups', (select coalesce(jsonb_agg(g.name order by g.name), '[]'::jsonb)
                 from public.joint_participants jp join public.groups g on g.id = jp.group_id
                where jp.schedule_id = sch.id and jp.status = 'JOINED'),
    'already_joined', exists (select 1 from public.joint_participants jp where jp.schedule_id = sch.id and jp.group_id = p_group),
    'require_approval', sch.require_approval);
end;
$$;

create function public.join_joint(p_code text, p_group uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'JOINT_SCHEDULE');
  sch public.schedules;
  existing public.joint_participants;
  st text;
begin
  sch := private.find_joint_by_code(p_code, p_group, me);
  if sch.id is null then
    return jsonb_build_object('status', 'NOT_FOUND');
  end if;
  select * into existing from public.joint_participants where schedule_id = sch.id and group_id = p_group;
  if found then
    return jsonb_build_object('status', 'ALREADY', 'schedule_id', sch.id);
  end if;
  st := case when sch.require_approval then 'PENDING' else 'JOINED' end;
  insert into public.joint_participants (schedule_id, group_id, status, joined_by) values (sch.id, p_group, st, me);
  perform private.write_audit(sch.group_id, me, 'joint.join_' || lower(st), 'schedule', sch.id, null,
    jsonb_build_object('group_id', p_group));
  insert into public.notifications (user_id, type, payload)
  select m.user_id, 'joint_join', jsonb_build_object(
           'schedule_id', sch.id, 'schedule_name', sch.name, 'status', st,
           'group_name', (select name from public.groups where id = p_group))
    from public.group_members m
   where m.group_id = sch.group_id and m.status = 'ACTIVE' and private.has_permission(sch.group_id, m.user_id, 'JOINT_SCHEDULE');
  return jsonb_build_object('status', st, 'schedule_id', sch.id);
end;
$$;

create function public.decide_joint_join(p_schedule uuid, p_group uuid, p_approve boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
begin
  select * into sch from public.schedules where id = p_schedule and kind = 'JOINT';
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'JOINT_SCHEDULE');
  if not exists (select 1 from public.joint_participants where schedule_id = p_schedule and group_id = p_group and status = 'PENDING') then
    raise exception 'no such request' using errcode = '22023';
  end if;
  if p_approve then
    update public.joint_participants set status = 'JOINED' where schedule_id = p_schedule and group_id = p_group;
  else
    delete from public.joint_participants where schedule_id = p_schedule and group_id = p_group;
  end if;
  perform private.write_audit(sch.group_id, me, case when p_approve then 'joint.approved' else 'joint.rejected' end,
    'schedule', p_schedule, null, jsonb_build_object('group_id', p_group));
end;
$$;

create function public.leave_joint(p_schedule uuid, p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid := private.require_permission(p_group, 'JOINT_SCHEDULE');
begin
  select * into sch from public.schedules where id = p_schedule and kind = 'JOINT';
  if not found or sch.group_id = p_group or not exists (
    select 1 from public.joint_participants where schedule_id = p_schedule and group_id = p_group) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if sch.joint_stage <> 'COLLECTING' then
    raise exception 'the joint schedule is finalized' using errcode = '22023';
  end if;
  delete from public.assignments where schedule_id = p_schedule and member_group_id = p_group;
  delete from public.joint_participants where schedule_id = p_schedule and group_id = p_group;
  perform private.write_audit(p_group, me, 'joint.left', 'schedule', p_schedule, null, null);
end;
$$;

-- ---------------------------------------------------------------------------
-- Ready, Finalize, Reopen, Share to my group
-- ---------------------------------------------------------------------------
create function public.set_group_ready(p_schedule uuid, p_group uuid, p_ready boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'JOINT_SCHEDULE');
  sch public.schedules;
begin
  select * into sch from public.schedules where id = p_schedule and kind = 'JOINT';
  if not found or not exists (
    select 1 from public.joint_participants where schedule_id = p_schedule and group_id = p_group and status = 'JOINED') then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if sch.joint_stage <> 'COLLECTING' then
    raise exception 'the joint schedule is finalized' using errcode = '22023';
  end if;
  update public.joint_participants set ready = coalesce(p_ready, false) where schedule_id = p_schedule and group_id = p_group;
  perform private.write_audit(p_group, me, case when p_ready then 'joint.ready' else 'joint.not_ready' end,
    'schedule', p_schedule, null, null);
end;
$$;

create function public.finalize_joint(p_schedule uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
  unfilled integer;
begin
  select * into sch from public.schedules where id = p_schedule and kind = 'JOINT';
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'JOINT_SCHEDULE');
  if sch.joint_stage <> 'COLLECTING' then
    raise exception 'the joint schedule is already finalized' using errcode = '22023';
  end if;
  if exists (select 1 from public.joint_participants where schedule_id = p_schedule and status = 'PENDING') then
    raise exception 'decide the groups waiting to join first' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.joint_participants where schedule_id = p_schedule and status = 'JOINED' and not ready) then
    raise exception 'every group must be marked ready first' using errcode = 'P0001';
  end if;
  select count(*) into unfilled from public.schedule_slots sl
   where sl.schedule_id = p_schedule and not exists (select 1 from public.assignments a where a.slot_id = sl.id);
  update public.schedules
     set joint_stage = 'FINALIZED', status = 'SHARED', shared_at = now(), revision = revision + 1,
         code_expires_at = now()
   where id = p_schedule;
  insert into public.notifications (user_id, type, payload)
  select distinct m.user_id, 'joint_finalized', jsonb_build_object(
           'schedule_id', p_schedule, 'schedule_name', sch.name, 'group_id', p.group_id,
           'group_name', (select name from public.groups where id = p.group_id))
    from public.joint_participants p
    join public.group_members m on m.group_id = p.group_id and m.status = 'ACTIVE'
   where p.schedule_id = p_schedule and p.status = 'JOINED'
     and private.has_permission(p.group_id, m.user_id, 'JOINT_SCHEDULE');
  perform private.write_audit(sch.group_id, me, 'joint.finalized', 'schedule', p_schedule, null,
    jsonb_build_object('unfilled', unfilled));
  return jsonb_build_object('finalized', true, 'unfilled', unfilled);
end;
$$;

create function public.reopen_joint(p_schedule uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
begin
  select * into sch from public.schedules where id = p_schedule and kind = 'JOINT';
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'JOINT_SCHEDULE');
  if sch.joint_stage <> 'FINALIZED' then
    raise exception 'the joint schedule is not finalized' using errcode = '22023';
  end if;
  if exists (select 1 from public.joint_participants where schedule_id = p_schedule and shared_at is not null) then
    raise exception 'a group has already shared it with its members' using errcode = 'P0001';
  end if;
  update public.schedules
     set joint_stage = 'COLLECTING', status = 'DRAFT', shared_at = null, code_expires_at = now() + interval '7 days'
   where id = p_schedule;
  update public.joint_participants set ready = false where schedule_id = p_schedule;
  perform private.write_audit(sch.group_id, me, 'joint.reopened', 'schedule', p_schedule, null, null);
end;
$$;

create function public.share_joint(p_schedule uuid, p_group uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'JOINT_SCHEDULE');
  sch public.schedules;
  gname text;
  tz text;
  people integer;
begin
  select * into sch from public.schedules where id = p_schedule and kind = 'JOINT';
  if not found or not exists (
    select 1 from public.joint_participants where schedule_id = p_schedule and group_id = p_group and status = 'JOINED') then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if sch.joint_stage <> 'FINALIZED' then
    raise exception 'the host has not finalized the joint schedule yet' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.joint_participants where schedule_id = p_schedule and group_id = p_group and shared_at is not null) then
    raise exception 'already shared with your group' using errcode = '22023';
  end if;
  update public.joint_participants set shared_at = now() where schedule_id = p_schedule and group_id = p_group;
  select name into gname from public.groups where id = p_group;
  select timezone into tz from public.groups where id = sch.group_id;

  insert into public.notifications (user_id, type, payload)
  select a.user_id, 'duty_assigned',
         jsonb_build_object(
           'schedule_id', p_schedule, 'schedule_name', sch.name, 'group_id', p_group, 'group_name', gname,
           'count', count(*),
           'first', (
             select jsonb_build_object('post', f.post_name, 'shift', f.shift_name, 'date', f.slot_date,
                      'when', to_char(f.starts_at at time zone tz, 'Dy DD Mon HH24:MI') || '-' || to_char(f.ends_at at time zone tz, 'HH24:MI'))
               from public.assignments fa
               join public.schedule_slots f on f.id = fa.slot_id
              where fa.schedule_id = p_schedule and fa.user_id = a.user_id
              order by f.starts_at limit 1))
    from public.assignments a
   where a.schedule_id = p_schedule and a.member_group_id = p_group
   group by a.user_id;
  get diagnostics people = row_count;
  perform private.write_audit(p_group, me, 'joint.shared', 'schedule', p_schedule, null,
    jsonb_build_object('people', people));
  return jsonb_build_object('shared', true, 'people_notified', people);
end;
$$;

-- ===========================================================================
-- Conflict rules: which group a person is placed from
-- ===========================================================================
drop function private.assignment_problems(uuid, uuid);
create function private.assignment_problems(p_slot uuid, p_user uuid, p_group uuid default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  sl public.schedule_slots;
  sch public.schedules;
  g public.groups;
  hg public.groups;
  po public.posts;
  gm public.group_members;
  out jsonb := '[]'::jsonb;
  r record;
  rest numeric;
  maxd integer;
  maxw integer;
  day_count integer := 0;
  week_count integer := 0;
  overlap_done boolean := false;
  rest_done boolean := false;
  restr jsonb;
  eligible boolean := true;
  own boolean;
begin
  select * into sl from public.schedule_slots where id = p_slot;
  select * into sch from public.schedules where id = sl.schedule_id;
  select * into hg from public.groups where id = sch.group_id;
  select * into g from public.groups where id = coalesce(p_group, sch.group_id);
  select * into gm from public.group_members where group_id = coalesce(p_group, sch.group_id) and user_id = p_user and status = 'ACTIVE';
  rest := coalesce((g.settings ->> 'restHours')::numeric, 0);
  maxd := coalesce((g.settings ->> 'maxShiftsPerDay')::integer, 1);
  maxw := coalesce((g.settings ->> 'maxShiftsPerWeek')::integer, 7);

  -- Sick, on break or on leave
  select u.kind, u.starts_at, u.ends_at into r
    from public.member_unavailability u
   where u.user_id = p_user and u.starts_at < sl.ends_at and u.ends_at > sl.starts_at
   order by u.starts_at limit 1;
  if r.kind is not null then
    out := out || jsonb_build_array(jsonb_build_object(
      'code', 'UNAVAILABLE', 'kind', r.kind, 'starts_at', r.starts_at, 'ends_at', r.ends_at,
      'until', to_char(r.ends_at at time zone hg.timezone, 'DD Mon')));
  end if;

  -- Eligible for the post (selected members or qualification tags)
  if sl.post_id is not null then
    select * into po from public.posts where id = sl.post_id;
    restr := po.restriction;
    if coalesce(jsonb_array_length(restr -> 'memberIds'), 0) > 0
       or coalesce(jsonb_array_length(restr -> 'tags'), 0) > 0 then
      eligible := (restr -> 'memberIds') ? p_user::text
        or coalesce(gm.qualification_tags, '{}') && array(select jsonb_array_elements_text(restr -> 'tags'));
    end if;
    if not eligible then
      out := out || jsonb_build_array(jsonb_build_object('code', 'NOT_ELIGIBLE'));
    end if;
  end if;

  -- The person's other assignments: in this schedule (draft) and in every shared schedule
  for r in
    select o.id as slot_id, o.starts_at, o.ends_at, o.slot_date, o.duty_name, o.post_name, o.shift_name,
           sc.group_id, gg.name as group_name, (sc.id = sch.id or sc.group_id = coalesce(p_group, sch.group_id)) as same_group
      from public.assignments a
      join public.schedule_slots o on o.id = a.slot_id
      join public.schedules sc on sc.id = o.schedule_id
      join public.groups gg on gg.id = sc.group_id
     where a.user_id = p_user and a.slot_id <> p_slot
       and (sc.id = sch.id or sc.status = 'SHARED')
     order by o.starts_at
  loop
    own := r.same_group;
    if r.starts_at < sl.ends_at and r.ends_at > sl.starts_at then
      if not overlap_done then
        overlap_done := true;
        out := out || jsonb_build_array(jsonb_build_object(
          'code', 'OVERLAP', 'group_name', r.group_name, 'starts_at', r.starts_at, 'ends_at', r.ends_at,
          'when', to_char(r.starts_at at time zone hg.timezone, 'Dy DD Mon HH24:MI') || '-' || to_char(r.ends_at at time zone hg.timezone, 'HH24:MI'),
          'post_name', case when own then r.post_name end, 'shift_name', case when own then r.shift_name end));
      end if;
    elsif rest > 0 and not rest_done
          and r.ends_at > sl.starts_at - make_interval(hours => rest::integer)
          and r.starts_at < sl.ends_at + make_interval(hours => rest::integer) then
      rest_done := true;
      out := out || jsonb_build_array(jsonb_build_object(
        'code', 'REST', 'hours', rest, 'group_name', r.group_name, 'starts_at', r.starts_at, 'ends_at', r.ends_at,
        'when', to_char(r.starts_at at time zone hg.timezone, 'Dy DD Mon HH24:MI') || '-' || to_char(r.ends_at at time zone hg.timezone, 'HH24:MI')));
    end if;
    if r.slot_date = sl.slot_date then
      day_count := day_count + 1;
    end if;
    if date_trunc('week', r.slot_date::timestamp) = date_trunc('week', sl.slot_date::timestamp) then
      week_count := week_count + 1;
    end if;
  end loop;

  if day_count + 1 > maxd then
    out := out || jsonb_build_array(jsonb_build_object('code', 'MAX_PER_DAY', 'count', day_count + 1, 'max', maxd));
  end if;
  if week_count + 1 > maxw then
    out := out || jsonb_build_array(jsonb_build_object('code', 'MAX_PER_WEEK', 'count', week_count + 1, 'max', maxw));
  end if;
  return out;
end;
$$;

-- ===========================================================================
-- Reading: list, board, picker
-- ===========================================================================
drop function public.list_schedules(uuid);
create function public.list_schedules(p_group uuid)
returns table (
  id uuid, name text, status text, period_type text, start_date date, end_date date,
  duty_names text[], slot_count integer, filled_count integer,
  locked_by_name text, updated_at timestamptz,
  kind text, joint_stage text, host_group_name text, i_am_host boolean, my_group_shared boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
begin
  return query
    select s.id, s.name, s.status, s.period_type, s.start_date, s.end_date,
           array(select d.name from public.duties d where d.id = any (s.duty_ids) order by d.name),
           (select count(*)::integer from public.schedule_slots x where x.schedule_id = s.id),
           (select count(*)::integer from public.assignments a where a.schedule_id = s.id),
           case when s.kind = 'GROUP' and s.locked_at > now() - interval '15 minutes'
                then (select p.display_name from public.profiles p where p.id = s.locked_by) end,
           s.updated_at,
           s.kind, s.joint_stage,
           (select g.name from public.groups g where g.id = s.group_id),
           (s.group_id = p_group),
           coalesce((select jp.shared_at is not null from public.joint_participants jp
                      where jp.schedule_id = s.id and jp.group_id = p_group), false)
      from public.schedules s
     where (s.group_id = p_group
            or exists (select 1 from public.joint_participants jp where jp.schedule_id = s.id and jp.group_id = p_group and jp.status = 'JOINED'))
       and private.can_view_schedule(s.id, me)
     order by s.start_date desc, s.created_at desc;
end;
$$;

-- The whole board: schedule details plus every slot with who is in it (and from which group).
create or replace function public.get_schedule(p_schedule uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  sch public.schedules;
  g public.groups;
  mine uuid[];
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found or me is null or not private.can_view_schedule(p_schedule, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select * into g from public.groups where id = sch.group_id;
  mine := case when sch.kind = 'JOINT' then private.my_joint_groups(p_schedule, me) else '{}'::uuid[] end;
  return jsonb_build_object(
    'id', sch.id, 'group_id', sch.group_id, 'name', sch.name, 'kind', sch.kind, 'status', sch.status,
    'period_type', sch.period_type, 'start_date', sch.start_date, 'end_date', sch.end_date,
    'revision', sch.revision, 'timezone', g.timezone,
    'locked_by', sch.locked_by,
    'locked_by_name', case when sch.kind = 'GROUP' and sch.locked_at > now() - interval '15 minutes'
      then (select p.display_name from public.profiles p where p.id = sch.locked_by) end,
    'locked_by_me', sch.kind = 'GROUP' and sch.locked_by = me and sch.locked_at > now() - interval '15 minutes',
    'joint', case when sch.kind = 'JOINT' then jsonb_build_object(
        'stage', sch.joint_stage,
        'host_group_id', sch.group_id, 'host_group_name', g.name,
        'code', case when private.has_permission(sch.group_id, me, 'JOINT_SCHEDULE') then sch.joint_code end,
        'code_expires_at', case when private.has_permission(sch.group_id, me, 'JOINT_SCHEDULE') then sch.code_expires_at end,
        'require_approval', sch.require_approval,
        'my_groups', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'name', x.name) order by x.name), '[]'::jsonb)
                        from public.groups x where x.id = any (mine)),
        'participants', (select coalesce(jsonb_agg(jsonb_build_object(
                'group_id', p.group_id, 'name', pg.name, 'status', p.status, 'ready', p.ready,
                'is_host', p.is_host, 'shared', p.shared_at is not null,
                'filled', (select count(*) from public.assignments a where a.schedule_id = sch.id and a.member_group_id = p.group_id))
                order by p.is_host desc, pg.name), '[]'::jsonb)
            from public.joint_participants p join public.groups pg on pg.id = p.group_id
           where p.schedule_id = sch.id
             and (p.status = 'JOINED' or cardinality(mine) > 0 and private.has_permission(sch.group_id, me, 'JOINT_SCHEDULE'))))
      end,
    'slots', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', sl.id, 'duty_id', sl.duty_id, 'duty_name', sl.duty_name, 'duty_color', sl.duty_color,
        'post_id', sl.post_id, 'post_name', sl.post_name, 'shift_id', sl.shift_id, 'shift_name', sl.shift_name,
        'date', sl.slot_date, 'unit', sl.unit, 'starts_at', sl.starts_at, 'ends_at', sl.ends_at,
        'start_local', to_char(sl.starts_at at time zone g.timezone, 'HH24:MI'),
        'end_local', to_char(sl.ends_at at time zone g.timezone, 'HH24:MI'),
        'locked', sl.locked, 'needs_replacement', sl.needs_replacement,
        'user_id', a.user_id, 'user_name', p.display_name, 'rank_title', gm.rank_title,
        'member_group_id', a.member_group_id, 'member_group_name', mg.name,
        'source', a.source, 'warnings', coalesce(a.warnings, '[]'::jsonb)
      ) order by sl.slot_date, sl.starts_at, sl.duty_name, sl.post_name, sl.shift_name, sl.unit)
      from public.schedule_slots sl
      left join public.assignments a on a.slot_id = sl.id
      left join public.profiles p on p.id = a.user_id
      left join public.groups mg on mg.id = a.member_group_id
      left join public.group_members gm on gm.group_id = a.member_group_id and gm.user_id = a.user_id
      where sl.schedule_id = sch.id), '[]'::jsonb)
  );
end;
$$;

-- Everyone who could fill a slot, with their state. For joint schedules the group is one of the
-- caller's participating groups (the people of other groups are not theirs to place).
drop function public.get_slot_candidates(uuid);
create function public.get_slot_candidates(p_slot uuid, p_group uuid default null)
returns table (
  user_id uuid, display_name text, rank_title text, qualification_tags text[],
  state text, problems jsonb, duties_in_schedule integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  sl public.schedule_slots;
  sch public.schedules;
  grp uuid;
  mine uuid[];
begin
  select * into sl from public.schedule_slots where id = p_slot;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select * into sch from public.schedules where id = sl.schedule_id;
  if sch.kind = 'JOINT' then
    mine := private.my_joint_groups(sch.id, auth.uid());
    if cardinality(mine) = 0 then
      raise exception 'forbidden' using errcode = '42501';
    end if;
    grp := coalesce(p_group, mine[1]);
    if not (grp = any (mine)) then
      raise exception 'forbidden' using errcode = '42501';
    end if;
  else
    perform private.require_permission(sch.group_id, 'SCHEDULE');
    grp := sch.group_id;
  end if;
  return query
    with c as (
      select m.user_id, p.display_name, m.rank_title, m.qualification_tags,
             private.assignment_problems(p_slot, m.user_id, grp) as problems,
             exists (select 1 from public.assignments a where a.slot_id = p_slot and a.user_id = m.user_id) as here
        from public.group_members m
        join public.profiles p on p.id = m.user_id
       where m.group_id = grp and m.status = 'ACTIVE'
    )
    select c.user_id, c.display_name, c.rank_title, c.qualification_tags,
           case
             when c.here then 'ASSIGNED_HERE'
             when c.problems @> '[{"code":"UNAVAILABLE"}]' then 'UNAVAILABLE'
             when c.problems @> '[{"code":"OVERLAP"}]' then 'ASSIGNED_ELSEWHERE'
             when c.problems @> '[{"code":"NOT_ELIGIBLE"}]' then 'NOT_ELIGIBLE'
             when c.problems @> '[{"code":"REST"}]' then 'REST_VIOLATION'
             when c.problems @> '[{"code":"MAX_PER_DAY"}]' or c.problems @> '[{"code":"MAX_PER_WEEK"}]' then 'MAX_SHIFTS'
             else 'AVAILABLE'
           end,
           c.problems,
           (select count(*)::integer from public.assignments a where a.schedule_id = sch.id and a.user_id = c.user_id)
      from c
     order by 5, c.display_name;
end;
$$;

-- ===========================================================================
-- The batch (solo and joint). Atomic; returns {applied, problems, inverse}.
-- In a joint schedule the caller needs JOINT_SCHEDULE in a participating group; every slot filled
-- by another group is read-only; a person can only be placed by the scheduler of their own group.
-- ===========================================================================
create or replace function public.apply_assignments(p_schedule uuid, p_ops jsonb, p_override_reason text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
  joint boolean;
  mine uuid[] := '{}';
  audit_group uuid;
  op jsonb;
  kind text;
  ids uuid[];
  sid uuid;
  a_state jsonb;
  b_state jsonb;
  orig jsonb := '{}'::jsonb;
  tgt jsonb := '{}'::jsonb;
  k text;
  v jsonb;
  o jsonb;
  who uuid;
  grp uuid;
  problems jsonb := '[]'::jsonb;
  found_problems jsonb;
  clear_inv jsonb := '[]'::jsonb;
  assign_inv jsonb := '[]'::jsonb;
  cnt integer := 0;
  reason text := nullif(btrim(coalesce(p_override_reason, '')), '');
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  joint := sch.kind = 'JOINT';
  if joint then
    me := auth.uid();
    mine := private.my_joint_groups(p_schedule, me);
    if me is null or cardinality(mine) = 0 then
      raise exception 'forbidden' using errcode = '42501';
    end if;
    if sch.joint_stage <> 'COLLECTING' then
      raise exception 'the joint schedule is finalized' using errcode = '22023';
    end if;
    audit_group := mine[1];
  else
    me := private.require_permission(sch.group_id, 'SCHEDULE');
    if sch.status <> 'DRAFT' then
      raise exception 'only drafts can be edited' using errcode = '22023';
    end if;
    audit_group := sch.group_id;
    perform private.take_lock(p_schedule, me);
  end if;
  if p_ops is null or jsonb_typeof(p_ops) <> 'array' or jsonb_array_length(p_ops) > 6000 then
    raise exception 'send a list of at most 6000 operations' using errcode = '22023';
  end if;

  begin
    -- 1. Compile the operations into the wanted state of every touched slot.
    for op in select * from jsonb_array_elements(p_ops) loop
      kind := op ->> 'op';
      ids := case kind
        when 'swap' then array[(op ->> 'a')::uuid, (op ->> 'b')::uuid]
        when 'assign' then array[(op ->> 'slot')::uuid]
        when 'remove' then array[(op ->> 'slot')::uuid]
        when 'lock' then array[(op ->> 'slot')::uuid]
        when 'unlock' then array[(op ->> 'slot')::uuid]
        when 'set' then array[(op ->> 'slot')::uuid]
        else null end;
      if ids is null then
        raise exception 'unknown operation %', coalesce(kind, '(none)') using errcode = '22023';
      end if;
      foreach sid in array ids loop
        if not (tgt ? sid::text) then
          -- The slot row is locked so two groups cannot fill the same slot at the same moment.
          select jsonb_build_object('user', a.user_id, 'locked', sl.locked, 'source', a.source, 'group', a.member_group_id)
            into v
            from public.schedule_slots sl left join public.assignments a on a.slot_id = sl.id
           where sl.id = sid and sl.schedule_id = p_schedule
             for update of sl;
          if v is null then
            raise exception 'slot does not belong to this schedule' using errcode = '22023';
          end if;
          orig := orig || jsonb_build_object(sid::text, v);
          tgt := tgt || jsonb_build_object(sid::text, v);
        end if;
      end loop;

      if kind = 'assign' or kind = 'set' then
        sid := ids[1];
        who := nullif(op ->> 'user', '')::uuid;
        if who is null and kind = 'assign' then
          raise exception 'assign needs a user' using errcode = '22023';
        end if;
        grp := null;
        if who is not null then
          -- The person's group: in a joint schedule one of the caller's own groups.
          select m.group_id into grp from public.group_members m
           where m.user_id = who and m.status = 'ACTIVE'
             and (case when joint then m.group_id = any (mine) else m.group_id = sch.group_id end)
           order by (m.group_id = sch.group_id) desc, m.group_id limit 1;
          if grp is null then
            raise exception 'forbidden: that person is not an active member of your group' using errcode = case when joint then '42501' else 'P0001' end;
          end if;
        end if;
        if kind = 'assign' then
          tgt := jsonb_set(tgt, array[ids[1]::text], (tgt -> ids[1]::text)
            || jsonb_build_object('user', who, 'group', grp, 'source', coalesce(op ->> 'source', 'MANUAL')));
        else
          tgt := jsonb_set(tgt, array[ids[1]::text], jsonb_build_object(
            'user', who, 'group', grp,
            'locked', coalesce((op ->> 'locked')::boolean, false),
            'source', case when who is null then null else coalesce(op ->> 'source', 'MANUAL') end));
        end if;
      elsif kind = 'remove' then
        tgt := jsonb_set(tgt, array[ids[1]::text], (tgt -> ids[1]::text)
          || jsonb_build_object('user', null, 'group', null, 'source', null));
      elsif kind = 'lock' or kind = 'unlock' then
        tgt := jsonb_set(tgt, array[ids[1]::text], (tgt -> ids[1]::text) || jsonb_build_object('locked', kind = 'lock'));
      elsif kind = 'swap' then
        a_state := tgt -> ids[1]::text;
        b_state := tgt -> ids[2]::text;
        tgt := jsonb_set(tgt, array[ids[1]::text],
          a_state || jsonb_build_object('user', b_state -> 'user', 'group', b_state -> 'group', 'source', b_state -> 'source'));
        tgt := jsonb_set(tgt, array[ids[2]::text],
          b_state || jsonb_build_object('user', a_state -> 'user', 'group', a_state -> 'group', 'source', a_state -> 'source'));
      end if;
    end loop;

    -- 2. Free the slots that lose their person, and apply lock changes.
    for k, v in select * from jsonb_each(tgt) loop
      o := orig -> k;
      if o = v then
        continue;
      end if;
      cnt := cnt + 1;
      if joint then
        -- Slots filled by another group are read-only; so are locks on empty slots.
        if (o -> 'user') <> 'null'::jsonb and not (((o ->> 'group')::uuid) = any (mine)) then
          raise exception 'forbidden: that slot was filled by another group' using errcode = '42501';
        end if;
        if (o -> 'user') = 'null'::jsonb and (v -> 'user') = 'null'::jsonb then
          raise exception 'forbidden: lock only the people of your own group' using errcode = '42501';
        end if;
      end if;
      if (o ->> 'locked')::boolean and (v ->> 'locked')::boolean and (o -> 'user') is distinct from (v -> 'user') then
        raise exception 'a locked slot cannot be changed; unlock it first' using errcode = 'P0001';
      end if;
      if (o -> 'user') is distinct from (v -> 'user') then
        delete from public.assignments where slot_id = k::uuid;
        update public.schedule_slots set needs_replacement = false where id = k::uuid;
      end if;
      update public.schedule_slots set locked = (v ->> 'locked')::boolean where id = k::uuid;
      -- The inverse restores exactly the old state; slots that were empty are cleared first.
      if (o -> 'user') = 'null'::jsonb then
        clear_inv := clear_inv || jsonb_build_array(jsonb_build_object(
          'op', 'set', 'slot', k, 'user', null, 'locked', (o ->> 'locked')::boolean));
      else
        assign_inv := assign_inv || jsonb_build_array(jsonb_build_object(
          'op', 'set', 'slot', k, 'user', o -> 'user', 'locked', (o ->> 'locked')::boolean, 'source', o -> 'source'));
      end if;
    end loop;

    -- 3. Place the new people one by one, checking each against what is already placed.
    for k, v in select * from jsonb_each(tgt) loop
      o := orig -> k;
      if (v -> 'user') = 'null'::jsonb or (o -> 'user') is not distinct from (v -> 'user') then
        continue;
      end if;
      grp := (v ->> 'group')::uuid;
      if joint and not (grp = any (mine)) then
        raise exception 'forbidden: that person is not an active member of your group' using errcode = '42501';
      end if;
      if not exists (
        select 1 from public.group_members m
         where m.group_id = grp and m.user_id = (v ->> 'user')::uuid and m.status = 'ACTIVE'
      ) then
        raise exception 'that person is not an active member of this group' using errcode = 'P0001';
      end if;
      found_problems := private.assignment_problems(k::uuid, (v ->> 'user')::uuid, grp);
      insert into public.assignments (slot_id, schedule_id, user_id, member_group_id, source, warnings, override_reason, assigned_by)
      values (k::uuid, p_schedule, (v ->> 'user')::uuid, grp, coalesce(v ->> 'source', 'MANUAL'),
              found_problems, case when jsonb_array_length(found_problems) > 0 then reason end, me);
      if jsonb_array_length(found_problems) > 0 then
        problems := problems || jsonb_build_array(jsonb_build_object(
          'slot', k, 'user', v ->> 'user', 'problems', found_problems));
      end if;
    end loop;

    if jsonb_array_length(problems) > 0 and reason is null then
      raise exception 'needs confirmation' using errcode = 'DL001';
    end if;
  exception when sqlstate 'DL001' then
    return jsonb_build_object('applied', false, 'problems', problems, 'inverse', '[]'::jsonb);
  end;

  if cnt > 0 then
    update public.schedules set revision = revision + 1 where id = p_schedule;
    perform private.write_audit(audit_group, me, 'schedule.edited', 'schedule', p_schedule, null,
      jsonb_build_object('changed_slots', cnt,
        'overrides', jsonb_array_length(problems), 'override_reason', reason));
  end if;
  return jsonb_build_object('applied', true, 'changed', cnt, 'problems', problems,
    'inverse', clear_inv || assign_inv);
end;
$$;

-- My Duties, reminders, sharing and auto-fill know about joint schedules
create or replace function public.my_duties(p_from date, p_to date)
returns table (
  assignment_id uuid, slot_id uuid, schedule_id uuid, schedule_name text,
  group_id uuid, group_name text, duty_name text, duty_color text, post_name text, shift_name text,
  slot_date date, starts_at timestamptz, ends_at timestamptz, start_local text, end_local text,
  co_workers jsonb
)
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
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 92 then
    raise exception 'ask for at most 92 days' using errcode = '22023';
  end if;
  return query
    select a.id, sl.id, sc.id, sc.name, sc.group_id, g.name, sl.duty_name, sl.duty_color, sl.post_name, sl.shift_name,
           sl.slot_date, sl.starts_at, sl.ends_at,
           to_char(sl.starts_at at time zone g.timezone, 'HH24:MI'),
           to_char(sl.ends_at at time zone g.timezone, 'HH24:MI'),
           coalesce((
             select jsonb_agg(jsonb_build_object(
                      'user_id', o.user_id, 'name', p.display_name, 'rank_title', gm.rank_title,
                      'group_name', og.name) order by p.display_name)
               from public.schedule_slots os
               join public.assignments o on o.slot_id = os.id and o.user_id <> me
               join public.profiles p on p.id = o.user_id
               join public.groups og on og.id = o.member_group_id
               left join public.group_members gm on gm.group_id = o.member_group_id and gm.user_id = o.user_id
              where os.schedule_id = sc.id and os.slot_date = sl.slot_date
                and os.post_name = sl.post_name and os.shift_name = sl.shift_name), '[]'::jsonb)
      from public.assignments a
      join public.schedule_slots sl on sl.id = a.slot_id
      join public.schedules sc on sc.id = sl.schedule_id
      join public.groups g on g.id = sc.group_id
     where a.user_id = me and sc.status = 'SHARED'
       and (sc.kind = 'GROUP' or exists (select 1 from public.joint_participants jp where jp.schedule_id = sc.id and jp.group_id = a.member_group_id and jp.shared_at is not null))
       and sl.slot_date between p_from and p_to
     order by sl.starts_at, sl.post_name;
end;
$$;

create or replace function private.send_duty_reminders(p_now timestamptz default now())
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  r record;
  sent integer := 0;
  evening_at timestamptz;
begin
  for r in
    select a.id as assignment_id, a.user_id, sl.starts_at, sl.ends_at, sl.slot_date, sl.post_name, sl.shift_name,
           sc.id as schedule_id, sc.group_id, g.name as group_name, g.timezone,
           coalesce(rs.evening_enabled, true) as evening_enabled, coalesce(rs.evening_hour, 20) as evening_hour,
           coalesce(rs.hour_before_enabled, true) as hour_enabled
      from public.assignments a
      join public.schedule_slots sl on sl.id = a.slot_id
      join public.schedules sc on sc.id = sl.schedule_id and sc.status = 'SHARED'
      join public.groups g on g.id = sc.group_id
      left join public.reminder_settings rs on rs.user_id = a.user_id
     where (sc.kind = 'GROUP' or exists (select 1 from public.joint_participants jp where jp.schedule_id = sc.id and jp.group_id = a.member_group_id and jp.shared_at is not null))
       and sl.starts_at > p_now and sl.starts_at < p_now + interval '2 days'
  loop
    evening_at := ((r.slot_date - 1)::timestamp + make_interval(hours => r.evening_hour)) at time zone r.timezone;
    if r.evening_enabled and p_now >= evening_at and p_now < r.starts_at - interval '1 hour'
       and not exists (select 1 from public.duty_reminders d where d.assignment_id = r.assignment_id and d.kind = 'EVENING') then
      insert into public.duty_reminders (assignment_id, kind) values (r.assignment_id, 'EVENING');
      perform private.notify(r.user_id, 'duty_reminder', jsonb_build_object(
        'kind', 'EVENING', 'schedule_id', r.schedule_id, 'group_id', r.group_id, 'group_name', r.group_name,
        'post', r.post_name, 'shift', r.shift_name, 'date', r.slot_date,
        'when', to_char(r.starts_at at time zone r.timezone, 'Dy DD Mon HH24:MI') || '-' || to_char(r.ends_at at time zone r.timezone, 'HH24:MI')));
      sent := sent + 1;
    end if;
    if r.hour_enabled and p_now >= r.starts_at - interval '1 hour'
       and not exists (select 1 from public.duty_reminders d where d.assignment_id = r.assignment_id and d.kind = 'HOUR') then
      insert into public.duty_reminders (assignment_id, kind) values (r.assignment_id, 'HOUR');
      perform private.notify(r.user_id, 'duty_reminder', jsonb_build_object(
        'kind', 'HOUR', 'schedule_id', r.schedule_id, 'group_id', r.group_id, 'group_name', r.group_name,
        'post', r.post_name, 'shift', r.shift_name, 'date', r.slot_date,
        'when', to_char(r.starts_at at time zone r.timezone, 'Dy DD Mon HH24:MI') || '-' || to_char(r.ends_at at time zone r.timezone, 'HH24:MI')));
      sent := sent + 1;
    end if;
  end loop;
  return sent;
end;
$$;

create or replace function public.share_schedule(p_schedule uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
  gname text;
  tz text;
  people integer;
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'SCHEDULE');
  if sch.status <> 'DRAFT' then
    raise exception 'only drafts can be shared' using errcode = '22023';
  end if;
  if sch.kind = 'JOINT' then
    raise exception 'a schedule shared with a code is finalized by the host and shared by each group' using errcode = '22023';
  end if;
  perform private.take_lock(p_schedule, me);
  if not exists (select 1 from public.assignments where schedule_id = p_schedule) then
    raise exception 'assign at least one person before sharing' using errcode = 'P0001';
  end if;
  select name, timezone into gname, tz from public.groups where id = sch.group_id;

  update public.schedules
     set status = 'SHARED', shared_at = now(), revision = revision + 1, locked_by = null, locked_at = null
   where id = p_schedule;

  -- Everyone on the schedule hears about it once, with their first duty as an example.
  insert into public.notifications (user_id, type, payload)
  select a.user_id, 'duty_assigned',
         jsonb_build_object(
           'schedule_id', p_schedule, 'schedule_name', sch.name, 'group_id', sch.group_id, 'group_name', gname,
           'count', count(*),
           'first', (
             select jsonb_build_object('post', f.post_name, 'shift', f.shift_name, 'date', f.slot_date,
                      'when', to_char(f.starts_at at time zone tz, 'Dy DD Mon HH24:MI') || '-' || to_char(f.ends_at at time zone tz, 'HH24:MI'))
               from public.assignments fa
               join public.schedule_slots f on f.id = fa.slot_id
              where fa.schedule_id = p_schedule and fa.user_id = a.user_id
              order by f.starts_at limit 1))
    from public.assignments a
   where a.schedule_id = p_schedule
   group by a.user_id;
  get diagnostics people = row_count;

  perform private.write_audit(sch.group_id, me, 'schedule.shared', 'schedule', p_schedule,
    jsonb_build_object('status', 'DRAFT'), jsonb_build_object('status', 'SHARED', 'people', people));
  return jsonb_build_object('shared', true, 'people_notified', people);
end;
$$;

create or replace function public.auto_fill_schedule(p_schedule uuid, p_options jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  zero constant uuid := '00000000-0000-0000-0000-000000000000';
  sch public.schedules;
  g public.groups;
  me uuid;
  only_empty boolean := coalesce((p_options ->> 'only_empty')::boolean, true);
  duty_ids uuid[] := array(select jsonb_array_elements_text(p_options -> 'duty_ids'))::uuid[];
  post_ids uuid[] := array(select jsonb_array_elements_text(p_options -> 'post_ids'))::uuid[];
  only_dates date[] := array(select jsonb_array_elements_text(p_options -> 'dates'))::date[];
  rest interval;
  maxd integer;
  maxw integer;
  cur record;
  pick uuid;
  cur_pid uuid;
  lvl integer;
  wk0 date;
  mo0 date;
  mo1 date;
  filled integer := 0;
  kept integer;
  total integer;
  unfilled jsonb := '[]'::jsonb;
  reason text;
  n_elig integer;
  n_avail integer;
  n_free integer;
  ops jsonb;
  applied jsonb;
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'SCHEDULE');
  if sch.status <> 'DRAFT' then
    raise exception 'only drafts can be edited' using errcode = '22023';
  end if;
  if sch.kind = 'JOINT' then
    raise exception 'joint schedules are filled by hand, group by group' using errcode = '22023';
  end if;
  perform private.take_lock(p_schedule, me);
  select * into g from public.groups where id = sch.group_id;
  rest := make_interval(hours => coalesce((g.settings ->> 'restHours')::integer, 0));
  maxd := coalesce((g.settings ->> 'maxShiftsPerDay')::integer, 1);
  maxw := coalesce((g.settings ->> 'maxShiftsPerWeek')::integer, 7);

  drop table if exists pg_temp.af_members, pg_temp.af_slots, pg_temp.af_busy, pg_temp.af_off,
                       pg_temp.af_elig, pg_temp.af_rot, pg_temp.af_out;

  create temp table af_members on commit drop as
    select m.user_id, m.qualification_tags as tags
      from public.group_members m
     where m.group_id = sch.group_id and m.status = 'ACTIVE';
  create unique index on pg_temp.af_members (user_id);

  -- Slots to fill: empty ones, and (when asked) those an earlier auto-fill filled. Never locked ones.
  create temp table af_slots on commit drop as
    select sl.id, coalesce(sl.post_id, zero) as pid, sl.slot_date, sl.starts_at, sl.ends_at,
           (a.id is not null) as was_auto, sl.unit, 0 as cands
      from public.schedule_slots sl
      left join public.assignments a on a.slot_id = sl.id
     where sl.schedule_id = p_schedule and not sl.locked
       and (a.id is null or (not only_empty and a.source = 'AUTO'))
       and (cardinality(duty_ids) = 0 or sl.duty_id = any (duty_ids))
       and (cardinality(post_ids) = 0 or sl.post_id = any (post_ids))
       and (cardinality(only_dates) = 0 or sl.slot_date = any (only_dates));
  create unique index on pg_temp.af_slots (id);
  select count(*) into total from pg_temp.af_slots;
  select count(*) into kept from public.assignments a
    where a.schedule_id = p_schedule and a.slot_id not in (select id from pg_temp.af_slots);

  -- What people already do: this draft's kept assignments and every shared schedule (any group).
  create temp table af_busy on commit drop as
    select a.user_id, o.slot_date, o.starts_at, o.ends_at
      from public.assignments a
      join public.schedule_slots o on o.id = a.slot_id
      join public.schedules sc on sc.id = o.schedule_id
     where a.user_id in (select user_id from pg_temp.af_members)
       and (sc.id = p_schedule or sc.status = 'SHARED')
       and a.slot_id not in (select id from pg_temp.af_slots);
  create index on pg_temp.af_busy (user_id, starts_at);

  create temp table af_off on commit drop as
    select u.user_id, u.starts_at, u.ends_at
      from public.member_unavailability u
     where u.user_id in (select user_id from pg_temp.af_members)
       and u.ends_at > sch.start_date::timestamptz - interval '2 days'
       and u.starts_at < (sch.end_date + 2)::timestamptz;
  create index on pg_temp.af_off (user_id, starts_at);

  -- Who may be put on each post.
  create temp table af_elig on commit drop as
    select p.pid, m.user_id
      from (select distinct pid from pg_temp.af_slots) p
      cross join pg_temp.af_members m
      left join public.posts po on po.id = p.pid
     where po.id is null
        or (coalesce(jsonb_array_length(po.restriction -> 'memberIds'), 0) = 0
            and coalesce(jsonb_array_length(po.restriction -> 'tags'), 0) = 0)
        or (po.restriction -> 'memberIds') ? m.user_id::text
        or coalesce(m.tags, '{}') && array(select jsonb_array_elements_text(po.restriction -> 'tags'));
  create index on pg_temp.af_elig (pid, user_id);

  -- Rotation: how often each person has served each post (shared schedules + what is kept here).
  create temp table af_rot on commit drop as
    select coalesce(o.post_id, zero) as pid, a.user_id, count(*)::integer as n
      from public.assignments a
      join public.schedule_slots o on o.id = a.slot_id
      join public.schedules sc on sc.id = o.schedule_id
     where a.user_id in (select user_id from pg_temp.af_members)
       and coalesce(o.post_id, zero) in (select pid from pg_temp.af_elig)
       and (sc.status = 'SHARED' or sc.id = p_schedule)
       and a.slot_id not in (select id from pg_temp.af_slots)
     group by 1, 2;
  create unique index on pg_temp.af_rot (pid, user_id);

  create temp table af_out (slot_id uuid, user_id uuid) on commit drop;

  -- Hardest slots first within the same start time: count who could take each slot right now.
  update pg_temp.af_slots t set cands = c.n
    from (
      select x.id, count(*)::integer as n
        from pg_temp.af_slots x
        join pg_temp.af_elig e on e.pid = x.pid
       where not exists (select 1 from pg_temp.af_off f where f.user_id = e.user_id and f.starts_at < x.ends_at and f.ends_at > x.starts_at)
         and not exists (select 1 from pg_temp.af_busy b where b.user_id = e.user_id and b.starts_at < x.ends_at + rest and b.ends_at > x.starts_at - rest)
       group by x.id
    ) c
   where c.id = t.id;

  for cur in select * from pg_temp.af_slots order by slot_date, starts_at, cands, pid, unit loop
    cur_pid := cur.pid;
    wk0 := date_trunc('week', cur.slot_date::timestamp)::date;
    mo0 := date_trunc('month', cur.slot_date::timestamp)::date;
    mo1 := (date_trunc('month', cur.slot_date::timestamp) + interval '1 month - 1 day')::date;
    -- The current rotation cycle of this post: the lowest number of turns among its eligible people.
    select coalesce(min(coalesce(r.n, 0)), 0) into lvl
      from pg_temp.af_elig e left join pg_temp.af_rot r on r.pid = e.pid and r.user_id = e.user_id
     where e.pid = cur_pid;

    select c.user_id into pick
      from (
        select e.user_id,
               coalesce(r.n, 0) as served,
               coalesce(b.wk, 0) as wk, coalesce(b.mo, 0) as mo, coalesce(b.dy, 0) as dy,
               coalesce(b.consec, false) as consec, b.last_end
          from pg_temp.af_elig e
          left join pg_temp.af_rot r on r.pid = e.pid and r.user_id = e.user_id
          left join (
            select x.user_id,
                   count(*) filter (where x.slot_date between wk0 and wk0 + 6) as wk,
                   count(*) filter (where x.slot_date between mo0 and mo1) as mo,
                   count(*) filter (where x.slot_date = cur.slot_date) as dy,
                   bool_or(x.slot_date in (cur.slot_date - 1, cur.slot_date + 1)) as consec,
                   bool_or(x.starts_at < cur.ends_at + rest and x.ends_at > cur.starts_at - rest) as conflict,
                   max(x.ends_at) filter (where x.ends_at <= cur.starts_at) as last_end
              from pg_temp.af_busy x
             where x.slot_date between least(mo0, cur.slot_date - 11) and greatest(mo1, wk0 + 6, cur.slot_date + 3)
             group by x.user_id
          ) b on b.user_id = e.user_id
         where e.pid = cur_pid
           and coalesce(b.conflict, false) = false
           and e.user_id not in (select f.user_id from pg_temp.af_off f where f.starts_at < cur.ends_at and f.ends_at > cur.starts_at)
      ) c
     where c.dy < maxd and c.wk < maxw
     order by (case when c.served <= lvl then 0 else 1 end) * 1000
              + c.wk * 50 + c.mo * 10 + (case when c.consec then 30 else 0 end)
              - least(coalesce(extract(epoch from cur.starts_at - c.last_end) / 3600, 240), 240) * 0.1,
              hashtext(sch.seed::text || cur.pid::text || cur.slot_date::text || cur.starts_at::text || cur.unit::text || c.user_id::text)
     limit 1;

    if pick is null then
      select count(*) into n_elig from pg_temp.af_elig e where e.pid = cur_pid;
      select count(*) into n_avail from pg_temp.af_elig e
       where e.pid = cur_pid
         and not exists (select 1 from pg_temp.af_off f where f.user_id = e.user_id and f.starts_at < cur.ends_at and f.ends_at > cur.starts_at);
      select count(*) into n_free from pg_temp.af_elig e
       where e.pid = cur_pid
         and not exists (select 1 from pg_temp.af_off f where f.user_id = e.user_id and f.starts_at < cur.ends_at and f.ends_at > cur.starts_at)
         and not exists (select 1 from pg_temp.af_busy b where b.user_id = e.user_id and b.starts_at < cur.ends_at + rest and b.ends_at > cur.starts_at - rest);
      reason := case when n_elig = 0 then 'NO_ELIGIBLE_MEMBERS'
                     when n_avail = 0 then 'ALL_UNAVAILABLE'
                     when n_free = 0 then 'ALL_BUSY'
                     else 'LIMITS_REACHED' end;
      unfilled := unfilled || jsonb_build_array(jsonb_build_object('slot', cur.id, 'reason', reason));
    else
      insert into pg_temp.af_out values (cur.id, pick);
      insert into pg_temp.af_busy values (pick, cur.slot_date, cur.starts_at, cur.ends_at);
      insert into pg_temp.af_rot (pid, user_id, n) values (cur_pid, pick, 1)
        on conflict (pid, user_id) do update set n = pg_temp.af_rot.n + 1;
      filled := filled + 1;
    end if;
  end loop;

  -- One batch: clear the earlier auto-fill results being redone, then place the new people.
  select coalesce(jsonb_agg(x), '[]'::jsonb) into ops from (
    select jsonb_build_object('op', 'remove', 'slot', id) as x from pg_temp.af_slots where was_auto
    union all
    select jsonb_build_object('op', 'assign', 'slot', slot_id, 'user', user_id, 'source', 'AUTO') from pg_temp.af_out
  ) q;
  if jsonb_array_length(ops) = 0 then
    return jsonb_build_object('applied', true, 'filled', 0, 'unfilled', unfilled, 'kept', kept,
      'considered', total, 'inverse', '[]'::jsonb, 'problems', '[]'::jsonb);
  end if;
  applied := public.apply_assignments(p_schedule, ops, 'Auto-fill');
  perform private.write_audit(sch.group_id, me, 'schedule.autofilled', 'schedule', p_schedule, null,
    jsonb_build_object('filled', filled, 'unfilled', jsonb_array_length(unfilled), 'kept', kept, 'only_empty', only_empty));
  return jsonb_build_object('applied', applied -> 'applied', 'filled', filled, 'unfilled', unfilled,
    'kept', kept, 'considered', total, 'inverse', applied -> 'inverse', 'problems', applied -> 'problems');
end;
$$;

-- ===========================================================================
-- Privileges
-- ===========================================================================
revoke all on function
  public.enable_joint(uuid),
  public.set_joint_options(uuid, timestamptz, boolean),
  public.regenerate_joint_code(uuid),
  public.preview_joint_code(text, uuid),
  public.join_joint(text, uuid),
  public.decide_joint_join(uuid, uuid, boolean),
  public.leave_joint(uuid, uuid),
  public.set_group_ready(uuid, uuid, boolean),
  public.finalize_joint(uuid),
  public.reopen_joint(uuid),
  public.share_joint(uuid, uuid),
  public.list_schedules(uuid),
  public.get_schedule(uuid),
  public.get_slot_candidates(uuid, uuid),
  public.apply_assignments(uuid, jsonb, text),
  public.acquire_schedule_lock(uuid),
  public.release_schedule_lock(uuid),
  public.share_schedule(uuid),
  public.auto_fill_schedule(uuid, jsonb),
  public.my_duties(date, date)
  from public, anon;
grant execute on function
  public.enable_joint(uuid),
  public.set_joint_options(uuid, timestamptz, boolean),
  public.regenerate_joint_code(uuid),
  public.preview_joint_code(text, uuid),
  public.join_joint(text, uuid),
  public.decide_joint_join(uuid, uuid, boolean),
  public.leave_joint(uuid, uuid),
  public.set_group_ready(uuid, uuid, boolean),
  public.finalize_joint(uuid),
  public.reopen_joint(uuid),
  public.share_joint(uuid, uuid),
  public.list_schedules(uuid),
  public.get_schedule(uuid),
  public.get_slot_candidates(uuid, uuid),
  public.apply_assignments(uuid, jsonb, text),
  public.acquire_schedule_lock(uuid),
  public.release_schedule_lock(uuid),
  public.share_schedule(uuid),
  public.auto_fill_schedule(uuid, jsonb),
  public.my_duties(date, date)
  to authenticated;
