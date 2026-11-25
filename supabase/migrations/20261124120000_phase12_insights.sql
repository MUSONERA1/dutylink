-- Phase 12: insights, statistics, swaps, revisions.
--
--   * "Not scheduled": active members with no duty in a schedule, with their availability.
--   * Member statistics from the shared schedules and the tasks (VIEW_STATS, or your own).
--   * Swap requests: a member offers a duty to a colleague (or exchanges duties), the colleague
--     accepts, a scheduler approves (the hard rules are checked again).
--   * Revisions: a shared schedule can be edited by schedulers; every edit makes revision N+1 with a
--     diff, only the people it touches are notified, and a system message goes to the group chat.
-- ===========================================================================

-- A swapped duty is marked with its own source.
alter table public.assignments drop constraint assignments_source_check;
alter table public.assignments add constraint assignments_source_check check (source in ('MANUAL', 'AUTO', 'SWAP'));

alter table public.schedules add column published_revision integer not null default 0;
alter table public.schedule_slots add column changed_rev integer not null default 0;
update public.schedules set published_revision = 1 where status = 'SHARED';

-- The first time a schedule is shared it becomes revision 1.
create function private.set_published_revision()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.status = 'SHARED' and old.status is distinct from 'SHARED' and new.published_revision = 0 then
    new.published_revision := 1;
  end if;
  return new;
end;
$$;
create trigger schedules_published_revision before update of status on public.schedules
  for each row execute function private.set_published_revision();
revoke all on function private.set_published_revision() from public, anon, authenticated;

create table public.schedule_revisions (
  id          uuid primary key default gen_random_uuid(),
  schedule_id uuid not null references public.schedules (id) on delete cascade,
  number      integer not null,
  created_by  uuid references public.profiles (id),
  created_at  timestamptz not null default now(),
  summary     jsonb not null default '{}'::jsonb,
  -- [{slot, from, to}] with user ids (null = empty)
  changes     jsonb not null default '[]'::jsonb,
  unique (schedule_id, number)
);
alter table public.schedule_revisions enable row level security;
create policy "revisions: who may see the schedule" on public.schedule_revisions for select to authenticated
  using (private.me_can_view_schedule(schedule_id));
revoke all on public.schedule_revisions from anon, authenticated;
grant select on public.schedule_revisions to authenticated;

-- Writes revision N+1 of a shared schedule and tells exactly the people it touches.
create function private.record_revision(p_schedule uuid, p_changes jsonb, p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  n integer;
  added integer;
  removed integer;
  tz text;
begin
  if jsonb_array_length(p_changes) = 0 then
    return;
  end if;
  select * into sch from public.schedules where id = p_schedule;
  select timezone into tz from public.groups where id = sch.group_id;
  n := sch.published_revision + 1;
  select count(*) filter (where c ->> 'to' is not null),
         count(*) filter (where c ->> 'from' is not null)
    into added, removed from jsonb_array_elements(p_changes) c;
  insert into public.schedule_revisions (schedule_id, number, created_by, summary, changes)
  values (p_schedule, n, p_user, jsonb_build_object('added', added, 'removed', removed, 'slots', jsonb_array_length(p_changes)), p_changes);
  update public.schedules set published_revision = n where id = p_schedule;
  update public.schedule_slots set changed_rev = n
   where id in (select (c ->> 'slot')::uuid from jsonb_array_elements(p_changes) c);

  insert into public.notifications (user_id, type, payload)
  select x.u, 'schedule_revised', jsonb_build_object(
           'schedule_id', p_schedule, 'schedule_name', sch.name, 'revision', n, 'group_id', sch.group_id,
           'changes', jsonb_agg(jsonb_build_object(
             'kind', x.kind, 'post', sl.post_name, 'shift', sl.shift_name, 'date', sl.slot_date,
             'when', to_char(sl.starts_at at time zone tz, 'Dy DD Mon HH24:MI') || '-' || to_char(sl.ends_at at time zone tz, 'HH24:MI')) order by sl.starts_at))
    from (
      select (c ->> 'to')::uuid as u, 'ADDED' as kind, (c ->> 'slot')::uuid as slot_id
        from jsonb_array_elements(p_changes) c
       where c ->> 'to' is not null and c ->> 'to' is distinct from c ->> 'from'
      union all
      select (c ->> 'from')::uuid, 'REMOVED', (c ->> 'slot')::uuid
        from jsonb_array_elements(p_changes) c
       where c ->> 'from' is not null and c ->> 'from' is distinct from c ->> 'to'
    ) x
    join public.schedule_slots sl on sl.id = x.slot_id
   where x.u is distinct from p_user
   group by x.u;

  perform private.add_system_message(private.ensure_group_conversation(sch.group_id),
    'Schedule "' || sch.name || '" was updated (revision ' || n || ').');
end;
$$;
revoke all on function private.record_revision(uuid, jsonb, uuid) from public, anon, authenticated;

create function public.list_schedule_revisions(p_schedule uuid)
returns table (
  number integer, created_at timestamptz, by_name text, added integer, removed integer, changes jsonb
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not private.can_view_schedule(p_schedule, auth.uid()) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  return query
    select r.number, r.created_at, p.display_name,
           coalesce((r.summary ->> 'added')::integer, 0), coalesce((r.summary ->> 'removed')::integer, 0),
           coalesce((
             select jsonb_agg(jsonb_build_object(
                      'post', sl.post_name, 'shift', sl.shift_name, 'date', sl.slot_date,
                      'from', fp.display_name, 'to', tp.display_name) order by sl.starts_at)
               from jsonb_array_elements(r.changes) c
               join public.schedule_slots sl on sl.id = (c ->> 'slot')::uuid
               left join public.profiles fp on fp.id = (c ->> 'from')::uuid
               left join public.profiles tp on tp.id = (c ->> 'to')::uuid), '[]'::jsonb)
      from public.schedule_revisions r
      left join public.profiles p on p.id = r.created_by
     where r.schedule_id = p_schedule
     order by r.number desc;
end;
$$;

-- ---------------------------------------------------------------------------
-- "Not scheduled": members with no duty in this schedule, and whether they could be
-- ---------------------------------------------------------------------------
create function public.unscheduled_members(p_schedule uuid)
returns table (
  user_id uuid, display_name text, rank_title text, group_name text,
  availability text, off_until date
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  groups uuid[];
  tz text;
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found or auth.uid() is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if sch.kind = 'JOINT' then
    groups := private.my_joint_groups(p_schedule, auth.uid());
    if cardinality(groups) = 0 then
      raise exception 'forbidden' using errcode = '42501';
    end if;
  else
    perform private.require_permission(sch.group_id, 'SCHEDULE');
    groups := array[sch.group_id];
  end if;
  select timezone into tz from public.groups where id = sch.group_id;
  return query
    select m.user_id, p.display_name, m.rank_title, g.name,
           coalesce(u.kind, 'AVAILABLE'), (u.ends_at at time zone tz)::date
      from public.group_members m
      join public.profiles p on p.id = m.user_id
      join public.groups g on g.id = m.group_id
      left join lateral (
        select x.kind, x.ends_at from public.member_unavailability x
         where x.user_id = m.user_id
           and x.starts_at < (sch.end_date + 1)::timestamp at time zone tz
           and x.ends_at > sch.start_date::timestamp at time zone tz
         order by x.starts_at limit 1
      ) u on true
     where m.group_id = any (groups) and m.status = 'ACTIVE'
       and not exists (select 1 from public.assignments a where a.schedule_id = p_schedule and a.user_id = m.user_id)
     order by (u.kind is null) desc, p.display_name;
end;
$$;

-- ---------------------------------------------------------------------------
-- Member statistics: from the shared schedules and the tasks of one group
-- ---------------------------------------------------------------------------
create function public.member_stats(p_group uuid, p_user uuid, p_from date, p_to date)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
  tz text;
  today date;
  days integer;
  scheduled integer;
  hours numeric;
  last_duty timestamptz;
  status text;
begin
  if p_user is distinct from me and not private.has_permission(p_group, me, 'VIEW_STATS') then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if not exists (select 1 from public.group_members m where m.group_id = p_group and m.user_id = p_user and m.status = 'ACTIVE') then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 366 then
    raise exception 'choose a period of at most a year' using errcode = '22023';
  end if;
  select timezone into tz from public.groups where id = p_group;
  today := (now() at time zone tz)::date;
  select count(*)::integer, coalesce(sum(extract(epoch from sl.ends_at - sl.starts_at)) / 3600, 0),
         count(distinct sl.slot_date)::integer
    into scheduled, hours, days
    from public.assignments a
    join public.schedule_slots sl on sl.id = a.slot_id
    join public.schedules sc on sc.id = sl.schedule_id and sc.status = 'SHARED'
   where a.user_id = p_user and a.member_group_id = p_group and sl.slot_date between p_from and p_to;
  select max(sl.ends_at) into last_duty
    from public.assignments a
    join public.schedule_slots sl on sl.id = a.slot_id
    join public.schedules sc on sc.id = sl.schedule_id and sc.status = 'SHARED'
   where a.user_id = p_user and a.member_group_id = p_group and sl.ends_at <= now();
  select coalesce((select q.kind from public.availability_requests q
                    where q.group_id = p_group and q.user_id = p_user and q.status = 'APPROVED'
                      and q.starts_on <= today and q.ends_on >= today limit 1), 'NORMAL') into status;
  return jsonb_build_object(
    'user_id', p_user,
    'name', (select display_name from public.profiles where id = p_user),
    'from', p_from, 'to', p_to,
    'times_scheduled', scheduled,
    'days_scheduled', days,
    'days_not_scheduled', (p_to - p_from + 1) - days,
    'hours', round(hours, 1),
    'per_post', coalesce((
      select jsonb_agg(jsonb_build_object('post', x.post_name, 'count', x.n) order by x.n desc, x.post_name)
        from (select sl.post_name, count(*)::integer as n
                from public.assignments a
                join public.schedule_slots sl on sl.id = a.slot_id
                join public.schedules sc on sc.id = sl.schedule_id and sc.status = 'SHARED'
               where a.user_id = p_user and a.member_group_id = p_group and sl.slot_date between p_from and p_to
               group by sl.post_name) x), '[]'::jsonb),
    'tasks_done', (select count(*)::integer from public.task_occurrences o
                    where o.group_id = p_group and o.assignee_id = p_user and o.status = 'DONE' and o.occ_date between p_from and p_to),
    'tasks_overdue', (select count(*)::integer from public.task_occurrences o
                       where o.group_id = p_group and o.assignee_id = p_user and o.status <> 'DONE' and o.due_at < now()
                         and o.occ_date between p_from and p_to),
    'last_duty_at', last_duty,
    'current_status', status);
end;
$$;

-- Everybody of a group in one table (VIEW_STATS).
create function public.list_member_stats(p_group uuid, p_from date, p_to date)
returns table (
  user_id uuid, display_name text, rank_title text, times_scheduled integer, hours numeric,
  days_not_scheduled integer, tasks_done integer, tasks_overdue integer, last_duty_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_permission(p_group, 'VIEW_STATS');
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 366 then
    raise exception 'choose a period of at most a year' using errcode = '22023';
  end if;
  return query
    select m.user_id, p.display_name, m.rank_title,
           coalesce(s.n, 0), coalesce(round(s.h, 1), 0), ((p_to - p_from + 1) - coalesce(s.d, 0))::integer,
           (select count(*)::integer from public.task_occurrences o where o.group_id = p_group and o.assignee_id = m.user_id
              and o.status = 'DONE' and o.occ_date between p_from and p_to),
           (select count(*)::integer from public.task_occurrences o where o.group_id = p_group and o.assignee_id = m.user_id
              and o.status <> 'DONE' and o.due_at < now() and o.occ_date between p_from and p_to),
           s.last_end
      from public.group_members m
      join public.profiles p on p.id = m.user_id
      left join lateral (
        select count(*)::integer as n, sum(extract(epoch from sl.ends_at - sl.starts_at)) / 3600 as h,
               count(distinct sl.slot_date)::integer as d,
               max(sl.ends_at) filter (where sl.ends_at <= now()) as last_end
          from public.assignments a
          join public.schedule_slots sl on sl.id = a.slot_id
          join public.schedules sc on sc.id = sl.schedule_id and sc.status = 'SHARED'
         where a.user_id = m.user_id and a.member_group_id = p_group and sl.slot_date between p_from and p_to
      ) s on true
     where m.group_id = p_group and m.status = 'ACTIVE'
     order by p.display_name;
end;
$$;

-- ---------------------------------------------------------------------------
-- Swaps
-- ---------------------------------------------------------------------------
create table public.swap_requests (
  id                    uuid primary key default gen_random_uuid(),
  group_id              uuid not null references public.groups (id) on delete cascade,
  schedule_id           uuid not null references public.schedules (id) on delete cascade,
  requester_id          uuid not null references public.profiles (id),
  requester_assignment  uuid not null references public.assignments (id) on delete cascade,
  target_id             uuid not null references public.profiles (id),
  -- Null: the colleague simply takes the duty over; set: the two exchange duties.
  target_assignment     uuid references public.assignments (id) on delete cascade,
  note                  text check (note is null or char_length(note) <= 300),
  status                text not null default 'PENDING_TARGET'
                        check (status in ('PENDING_TARGET', 'PENDING_SCHEDULER', 'APPROVED', 'REJECTED', 'CANCELLED')),
  decided_by            uuid references public.profiles (id),
  decision_comment      text check (decision_comment is null or char_length(decision_comment) <= 300),
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  check (requester_id <> target_id)
);
create index swap_requests_group on public.swap_requests (group_id, status);
create trigger swap_requests_set_updated_at before update on public.swap_requests
  for each row execute function public.set_updated_at();
alter table public.swap_requests enable row level security;
create policy "swaps: the two people and the schedulers" on public.swap_requests for select to authenticated
  using (requester_id = (select auth.uid()) or target_id = (select auth.uid())
         or private.me_has_permission(group_id, 'SCHEDULE'));
revoke all on public.swap_requests from anon, authenticated;
grant select on public.swap_requests to authenticated;

-- Colleagues of my group and the duties they could exchange for the one I want to give away.
create function public.swap_candidates(p_assignment uuid)
returns table (
  user_id uuid, display_name text, rank_title text,
  assignment_id uuid, post_name text, shift_name text, slot_date date, start_local text, end_local text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  a public.assignments;
  sch public.schedules;
  mine public.schedule_slots;
  tz text;
begin
  select * into a from public.assignments where id = p_assignment;
  if not found or me is null or a.user_id <> me then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select * into sch from public.schedules where id = a.schedule_id;
  select * into mine from public.schedule_slots where id = a.slot_id;
  select timezone into tz from public.groups where id = sch.group_id;
  return query
    select m.user_id, p.display_name, m.rank_title,
           t.id, ts.post_name, ts.shift_name, ts.slot_date,
           to_char(ts.starts_at at time zone tz, 'HH24:MI'), to_char(ts.ends_at at time zone tz, 'HH24:MI')
      from public.group_members m
      join public.profiles p on p.id = m.user_id
      left join public.assignments t on t.schedule_id = a.schedule_id and t.user_id = m.user_id and t.member_group_id = a.member_group_id
      left join public.schedule_slots ts on ts.id = t.slot_id and ts.starts_at > now()
     where m.group_id = a.member_group_id and m.status = 'ACTIVE' and m.user_id <> me
       and (t.id is null or ts.id is not null)
     order by p.display_name, ts.starts_at;
end;
$$;

create function public.request_swap(
  p_assignment uuid, p_target uuid, p_target_assignment uuid default null, p_note text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  a public.assignments;
  sl public.schedule_slots;
  sch public.schedules;
  t public.assignments;
  rid uuid;
  nm text;
begin
  select * into a from public.assignments where id = p_assignment;
  if not found or me is null or a.user_id <> me then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select * into sl from public.schedule_slots where id = a.slot_id;
  select * into sch from public.schedules where id = a.schedule_id;
  if sch.status <> 'SHARED' then
    raise exception 'only a shared schedule can be swapped' using errcode = '22023';
  end if;
  if sl.starts_at <= now() then
    raise exception 'this duty has already started' using errcode = '22023';
  end if;
  if p_target is null or p_target = me or not exists (
    select 1 from public.group_members m where m.group_id = a.member_group_id and m.user_id = p_target and m.status = 'ACTIVE'
  ) then
    raise exception 'choose a colleague of your group' using errcode = '22023';
  end if;
  if p_target_assignment is not null then
    select * into t from public.assignments where id = p_target_assignment;
    if not found or t.user_id <> p_target or t.schedule_id <> a.schedule_id or t.member_group_id <> a.member_group_id then
      raise exception 'that duty does not belong to your colleague' using errcode = '22023';
    end if;
    if (select starts_at from public.schedule_slots where id = t.slot_id) <= now() then
      raise exception 'that duty has already started' using errcode = '22023';
    end if;
  end if;
  if exists (
    select 1 from public.swap_requests r
     where r.requester_assignment = p_assignment and r.status in ('PENDING_TARGET', 'PENDING_SCHEDULER')
  ) then
    raise exception 'you already asked to swap this duty' using errcode = 'P0001';
  end if;
  insert into public.swap_requests (group_id, schedule_id, requester_id, requester_assignment, target_id, target_assignment, note)
  values (a.member_group_id, a.schedule_id, me, p_assignment, p_target, p_target_assignment, nullif(btrim(coalesce(p_note, '')), ''))
  returning id into rid;
  select display_name into nm from public.profiles where id = me;
  perform private.notify(p_target, 'swap_request', jsonb_build_object(
    'swap_id', rid, 'group_id', a.member_group_id, 'from', nm, 'post', sl.post_name, 'shift', sl.shift_name, 'date', sl.slot_date,
    'exchange', p_target_assignment is not null));
  perform private.write_audit(a.member_group_id, me, 'swap.requested', 'swap_request', rid, null,
    jsonb_build_object('target', p_target, 'exchange', p_target_assignment is not null));
  return rid;
end;
$$;

create function public.respond_swap(p_swap uuid, p_accept boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  r public.swap_requests;
  nm text;
begin
  select * into r from public.swap_requests where id = p_swap;
  if not found or me is null or r.target_id <> me then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if r.status <> 'PENDING_TARGET' then
    raise exception 'this request was already answered' using errcode = '22023';
  end if;
  update public.swap_requests set status = case when p_accept then 'PENDING_SCHEDULER' else 'REJECTED' end where id = p_swap;
  select display_name into nm from public.profiles where id = me;
  perform private.notify(r.requester_id, 'swap_answered', jsonb_build_object(
    'swap_id', p_swap, 'group_id', r.group_id, 'by', nm, 'accepted', p_accept, 'stage', 'colleague'));
  if p_accept then
    insert into public.notifications (user_id, type, payload)
    select m.user_id, 'swap_waiting', jsonb_build_object('swap_id', p_swap, 'group_id', r.group_id)
      from public.group_members m
     where m.group_id = r.group_id and m.status = 'ACTIVE'
       and (private.has_permission(r.group_id, m.user_id, 'SCHEDULE') or private.has_permission(r.group_id, m.user_id, 'JOINT_SCHEDULE'));
  end if;
  perform private.write_audit(r.group_id, me, case when p_accept then 'swap.accepted' else 'swap.declined' end, 'swap_request', p_swap, null, null);
end;
$$;

create function public.cancel_swap(p_swap uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  r public.swap_requests;
begin
  select * into r from public.swap_requests where id = p_swap;
  if not found or me is null or r.requester_id <> me then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if r.status not in ('PENDING_TARGET', 'PENDING_SCHEDULER') then
    raise exception 'this request was already answered' using errcode = '22023';
  end if;
  update public.swap_requests set status = 'CANCELLED' where id = p_swap;
end;
$$;

create function public.decide_swap(p_swap uuid, p_approve boolean, p_comment text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  r public.swap_requests;
  ra public.assignments;
  ta public.assignments;
  codes text;
  changes jsonb;
begin
  select * into r from public.swap_requests where id = p_swap;
  if not found or me is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  -- The scheduler of the group the two people belong to.
  if not (private.has_permission(r.group_id, me, 'SCHEDULE') or private.has_permission(r.group_id, me, 'JOINT_SCHEDULE')) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if r.status <> 'PENDING_SCHEDULER' then
    raise exception 'this request is not waiting for a scheduler' using errcode = '22023';
  end if;
  if p_comment is not null and char_length(p_comment) > 300 then
    raise exception 'the comment is too long' using errcode = '22023';
  end if;

  if not p_approve then
    update public.swap_requests set status = 'REJECTED', decided_by = me, decision_comment = nullif(btrim(coalesce(p_comment, '')), '') where id = p_swap;
    perform private.notify(r.requester_id, 'swap_answered', jsonb_build_object('swap_id', p_swap, 'group_id', r.group_id, 'accepted', false, 'stage', 'scheduler', 'comment', p_comment));
    perform private.notify(r.target_id, 'swap_answered', jsonb_build_object('swap_id', p_swap, 'group_id', r.group_id, 'accepted', false, 'stage', 'scheduler', 'comment', p_comment));
    perform private.write_audit(r.group_id, me, 'swap.rejected', 'swap_request', p_swap, null, null);
    return;
  end if;

  select * into ra from public.assignments where id = r.requester_assignment;
  if not found or ra.user_id <> r.requester_id then
    raise exception 'the duty has changed since the request' using errcode = '22023';
  end if;
  if r.target_assignment is not null then
    select * into ta from public.assignments where id = r.target_assignment;
    if not found or ta.user_id <> r.target_id then
      raise exception 'the duty has changed since the request' using errcode = '22023';
    end if;
  end if;

  begin
    -- Do the swap, then check the rules again for everybody who moved; undo everything if one breaks.
    update public.assignments set user_id = r.target_id, source = 'SWAP', warnings = '[]'::jsonb where id = ra.id;
    if ta.id is not null then
      update public.assignments set user_id = r.requester_id, source = 'SWAP', warnings = '[]'::jsonb where id = ta.id;
    end if;
    select string_agg(distinct c ->> 'code', ', ') into codes from (
      select jsonb_array_elements(private.assignment_problems(ra.slot_id, r.target_id, ra.member_group_id)) c
      union all
      select jsonb_array_elements(private.assignment_problems(ta.slot_id, r.requester_id, ta.member_group_id)) c where ta.id is not null
    ) q;
    if codes is not null then
      raise exception 'the swap would break the rules (%)', codes using errcode = 'DL002';
    end if;
  exception when sqlstate 'DL002' then
    raise exception 'the swap would break the rules (%)', codes using errcode = 'P0001';
  end;

  update public.swap_requests set status = 'APPROVED', decided_by = me, decision_comment = nullif(btrim(coalesce(p_comment, '')), '') where id = p_swap;
  changes := jsonb_build_array(jsonb_build_object('slot', ra.slot_id, 'from', r.requester_id, 'to', r.target_id));
  if ta.id is not null then
    changes := changes || jsonb_build_array(jsonb_build_object('slot', ta.slot_id, 'from', r.target_id, 'to', r.requester_id));
  end if;
  perform private.record_revision(r.schedule_id, changes, me);
  perform private.notify(r.requester_id, 'swap_answered', jsonb_build_object('swap_id', p_swap, 'group_id', r.group_id, 'accepted', true, 'stage', 'scheduler'));
  perform private.notify(r.target_id, 'swap_answered', jsonb_build_object('swap_id', p_swap, 'group_id', r.group_id, 'accepted', true, 'stage', 'scheduler'));
  perform private.write_audit(r.group_id, me, 'swap.approved', 'swap_request', p_swap, null,
    jsonb_build_object('requester', r.requester_id, 'target', r.target_id, 'exchange', ta.id is not null));
end;
$$;

-- mine: swaps I asked for or was asked; inbox: everything for the schedulers of the group.
create function public.list_swap_requests(p_group uuid, p_scope text default 'mine')
returns table (
  id uuid, status text, requester_id uuid, requester_name text, target_id uuid, target_name text, note text,
  give_post text, give_shift text, give_date date, give_start text, give_end text,
  take_post text, take_shift text, take_date date, take_start text, take_end text,
  decision_comment text, created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
  tz text;
begin
  if p_scope = 'inbox' then
    if not (private.has_permission(p_group, me, 'SCHEDULE') or private.has_permission(p_group, me, 'JOINT_SCHEDULE')) then
      raise exception 'forbidden' using errcode = '42501';
    end if;
  elsif p_scope <> 'mine' then
    raise exception 'scope must be mine or inbox' using errcode = '22023';
  end if;
  select g.timezone into tz from public.groups g where g.id = p_group;
  return query
    select r.id, r.status, r.requester_id, rp.display_name, r.target_id, tp.display_name, r.note,
           gs.post_name, gs.shift_name, gs.slot_date, to_char(gs.starts_at at time zone tz, 'HH24:MI'), to_char(gs.ends_at at time zone tz, 'HH24:MI'),
           ts.post_name, ts.shift_name, ts.slot_date, to_char(ts.starts_at at time zone tz, 'HH24:MI'), to_char(ts.ends_at at time zone tz, 'HH24:MI'),
           r.decision_comment, r.created_at
      from public.swap_requests r
      join public.profiles rp on rp.id = r.requester_id
      join public.profiles tp on tp.id = r.target_id
      join public.assignments ga on ga.id = r.requester_assignment
      join public.schedule_slots gs on gs.id = ga.slot_id
      left join public.assignments ta on ta.id = r.target_assignment
      left join public.schedule_slots ts on ts.id = ta.slot_id
     where r.group_id = p_group and (p_scope = 'inbox' or r.requester_id = me or r.target_id = me)
     order by (r.status in ('PENDING_TARGET', 'PENDING_SCHEDULER')) desc, r.created_at desc;
end;
$$;

-- ===========================================================================
-- Editing a shared schedule makes a revision; the board shows which revision it is on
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
    if sch.status = 'ARCHIVED' then
      raise exception 'archived schedules cannot be edited' using errcode = '22023';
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

  if cnt > 0 and sch.status = 'SHARED' and not joint then
    -- Edits after sharing: revision N+1, only the people it touches are told.
    perform private.record_revision(p_schedule, (
      select coalesce(jsonb_agg(jsonb_build_object('slot', e.k, 'from', orig -> e.k -> 'user', 'to', e.v -> 'user')), '[]'::jsonb)
        from jsonb_each(tgt) as e(k, v)
       where (orig -> e.k -> 'user') is distinct from (e.v -> 'user')), me);
  end if;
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
    'revision', sch.revision, 'published_revision', sch.published_revision, 'timezone', g.timezone,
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
        'locked', sl.locked, 'needs_replacement', sl.needs_replacement, 'changed_rev', sl.changed_rev,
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

-- ===========================================================================
-- Privileges
-- ===========================================================================
revoke all on function
  public.list_schedule_revisions(uuid),
  public.unscheduled_members(uuid),
  public.member_stats(uuid, uuid, date, date),
  public.list_member_stats(uuid, date, date),
  public.swap_candidates(uuid),
  public.request_swap(uuid, uuid, uuid, text),
  public.respond_swap(uuid, boolean),
  public.cancel_swap(uuid),
  public.decide_swap(uuid, boolean, text),
  public.list_swap_requests(uuid, text),
  public.apply_assignments(uuid, jsonb, text),
  public.get_schedule(uuid)
  from public, anon;
grant execute on function
  public.list_schedule_revisions(uuid),
  public.unscheduled_members(uuid),
  public.member_stats(uuid, uuid, date, date),
  public.list_member_stats(uuid, date, date),
  public.swap_candidates(uuid),
  public.request_swap(uuid, uuid, uuid, text),
  public.respond_swap(uuid, boolean),
  public.cancel_swap(uuid),
  public.decide_swap(uuid, boolean, text),
  public.list_swap_requests(uuid, text),
  public.apply_assignments(uuid, jsonb, text),
  public.get_schedule(uuid)
  to authenticated;
