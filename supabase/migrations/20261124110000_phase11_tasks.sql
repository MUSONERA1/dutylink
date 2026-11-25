-- Phase 11: tasks, one-time and routine.
--
-- A task is a saved template like a duty: leaders with MANAGE_TASKS create it once; occurrences (one per
-- day for routine tasks) are generated 14 days ahead by a job and whenever the task, the availability of
-- a member or a shared schedule changes. Assign modes:
--   FIXED      the same people every time (the creator is warned when one of them becomes unavailable)
--   ROTATE     one person per occurrence from a pool, fair rotation, skipping people on sick/break
--   POST_SHIFT everyone who works a given post and shift that day (from shared schedules)
-- ===========================================================================

create table public.tasks (
  id              uuid primary key default gen_random_uuid(),
  group_id        uuid not null references public.groups (id) on delete cascade,
  title           text not null check (char_length(btrim(title)) between 1 and 80),
  description     text check (description is null or char_length(description) <= 1000),
  location        text check (location is null or char_length(location) <= 120),
  priority        text not null default 'NORMAL' check (priority in ('NORMAL', 'HIGH')),
  checklist       jsonb not null default '[]'::jsonb,
  attachment_path text,
  timing          text not null check (timing in ('ONCE', 'ROUTINE')),
  start_date      date not null,
  end_date        date,
  -- Optional window of the day (group time) and an optional deadline time.
  start_time      time,
  end_time        time,
  due_time        time,
  rrule           text check (rrule is null or private.rrule_is_valid(rrule)),
  assign_mode     text not null check (assign_mode in ('FIXED', 'ROTATE', 'POST_SHIFT')),
  assignee_ids    uuid[] not null default '{}',
  rotation_pool   uuid[] not null default '{}',
  post_id         uuid references public.posts (id) on delete set null,
  shift_id        uuid references public.shifts (id) on delete set null,
  notify_creator  boolean not null default false,
  active          boolean not null default true,
  created_by      uuid references public.profiles (id),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  check (end_date is null or end_date >= start_date),
  check ((timing = 'ROUTINE') = (rrule is not null))
);
create index tasks_group on public.tasks (group_id, active);
create trigger tasks_set_updated_at before update on public.tasks
  for each row execute function public.set_updated_at();

create table public.task_occurrences (
  id              uuid primary key default gen_random_uuid(),
  task_id         uuid not null references public.tasks (id) on delete cascade,
  group_id        uuid not null references public.groups (id) on delete cascade,
  occ_date        date not null,
  starts_at       timestamptz not null,
  due_at          timestamptz not null,
  -- True when the task has an explicit time window (it then counts as "busy" for scheduling).
  has_window      boolean not null default false,
  assignee_id     uuid references public.profiles (id) on delete set null,
  status          text not null default 'PENDING' check (status in ('PENDING', 'DONE', 'OVERDUE')),
  needs_reassign  boolean not null default false,
  checklist_state jsonb not null default '[]'::jsonb,
  note            text check (note is null or char_length(note) <= 1000),
  photo_path      text,
  completed_at    timestamptz,
  created_at      timestamptz not null default now()
);
create unique index task_occurrences_person on public.task_occurrences (task_id, occ_date, assignee_id)
  where assignee_id is not null;
create index task_occurrences_assignee on public.task_occurrences (assignee_id, occ_date);
create index task_occurrences_task on public.task_occurrences (task_id, occ_date);

create table public.task_reminders (
  occurrence_id uuid primary key references public.task_occurrences (id) on delete cascade,
  sent_at       timestamptz not null default now()
);

alter table public.tasks enable row level security;
alter table public.task_occurrences enable row level security;
alter table public.task_reminders enable row level security;

-- Everyone in the group reads the task definitions; occurrences belong to the assignee and the leaders.
create policy "tasks: members read" on public.tasks for select to authenticated
  using (private.me_in_group(group_id));
create policy "occurrences: assignee or task leaders" on public.task_occurrences for select to authenticated
  using (assignee_id = (select auth.uid()) or private.me_has_permission(group_id, 'MANAGE_TASKS'));
revoke all on public.tasks, public.task_occurrences, public.task_reminders from anon, authenticated;
grant select on public.tasks, public.task_occurrences to authenticated;

-- Task files and completion photos: <group id>/files/... by leaders, <group id>/photos/<user id>/... by members.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('task-files', 'task-files', false, 5242880, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do nothing;

create policy "task-files: members of the group read"
  on storage.objects for select to authenticated
  using (bucket_id = 'task-files' and private.me_in_group(private.uuid_or_null((storage.foldername(name))[1])));

create policy "task-files: leaders attach, members add completion photos"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'task-files' and (
    ((storage.foldername(name))[2] = 'files'
       and private.me_has_permission(private.uuid_or_null((storage.foldername(name))[1]), 'MANAGE_TASKS'))
    or ((storage.foldername(name))[2] = 'photos'
       and (storage.foldername(name))[3] = (select auth.uid())::text
       and private.me_in_group(private.uuid_or_null((storage.foldername(name))[1])))
  ));

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
-- Is the person off (sick, break, leave) at any time of this day in the group's time zone?
create function private.is_off_on(p_user uuid, p_date date, p_tz text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.member_unavailability u
     where u.user_id = p_user
       and u.starts_at < (p_date + 1)::timestamp at time zone p_tz
       and u.ends_at > p_date::timestamp at time zone p_tz
  );
$$;
revoke all on function private.is_off_on(uuid, date, text) from public, anon, authenticated;

-- Fair rotation for one occurrence: among the pool members who are active and not off that day, the one
-- with the fewest turns so far; ties go to whoever waited longest, then the order of the pool.
create function private.pick_rotation_member(p_task uuid, p_date date)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  t public.tasks;
  tz text;
  pick uuid;
begin
  select * into t from public.tasks where id = p_task;
  select timezone into tz from public.groups where id = t.group_id;
  select m.uid into pick
    from unnest(t.rotation_pool) with ordinality as m(uid, pos)
    join public.group_members gm on gm.group_id = t.group_id and gm.user_id = m.uid and gm.status = 'ACTIVE'
   where not private.is_off_on(m.uid, p_date, tz)
   order by (select count(*) from public.task_occurrences o where o.task_id = p_task and o.assignee_id = m.uid),
            (select max(o.occ_date) from public.task_occurrences o where o.task_id = p_task and o.assignee_id = m.uid) nulls first,
            m.pos
   limit 1;
  return pick;
end;
$$;
revoke all on function private.pick_rotation_member(uuid, date) from public, anon, authenticated;

-- Creates the occurrences of one task from p_from for p_days days (only the missing ones).
create function private.generate_task_occurrences(p_task uuid, p_from date, p_days integer default 14)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.tasks;
  tz text;
  d date;
  starts timestamptz;
  due timestamptz;
  win boolean;
  who uuid;
  made integer := 0;
  got integer;
begin
  select * into t from public.tasks where id = p_task and active;
  if not found then
    return 0;
  end if;
  select timezone into tz from public.groups where id = t.group_id;
  win := t.start_time is not null and t.end_time is not null;
  for d in
    select x from (
      select t.start_date as x where t.timing = 'ONCE' and t.start_date between p_from and p_from + p_days
      union all
      select r from public.routine_dates(t.rrule, t.start_date, t.end_date, '{}', greatest(p_from, t.start_date), p_from + p_days) r
       where t.timing = 'ROUTINE'
    ) q order by x
  loop
    starts := (d + coalesce(t.start_time, time '00:00'))::timestamp at time zone tz;
    due := case
      when t.due_time is not null then (d + t.due_time)::timestamp at time zone tz
      when t.end_time is not null then (d + case when t.end_time <= coalesce(t.start_time, time '00:00') then 1 else 0 end + t.end_time)::timestamp at time zone tz
      else ((d + 1)::timestamp at time zone tz) - interval '1 minute' end;

    if t.assign_mode = 'FIXED' then
      for who in select a from unnest(t.assignee_ids) a
                  where exists (select 1 from public.group_members gm where gm.group_id = t.group_id and gm.user_id = a and gm.status = 'ACTIVE')
      loop
        insert into public.task_occurrences (task_id, group_id, occ_date, starts_at, due_at, has_window, assignee_id, needs_reassign)
        values (p_task, t.group_id, d, starts, due, win, who, private.is_off_on(who, d, tz))
        on conflict do nothing;
        get diagnostics got = row_count;
        made := made + got;
      end loop;
    elsif t.assign_mode = 'ROTATE' then
      if not exists (select 1 from public.task_occurrences o where o.task_id = p_task and o.occ_date = d) then
        who := private.pick_rotation_member(p_task, d);
        insert into public.task_occurrences (task_id, group_id, occ_date, starts_at, due_at, has_window, assignee_id, needs_reassign)
        values (p_task, t.group_id, d, starts, due, win, who, who is null);
        made := made + 1;
      end if;
    else
      for who in
        select distinct a.user_id
          from public.assignments a
          join public.schedule_slots sl on sl.id = a.slot_id
          join public.schedules sc on sc.id = sl.schedule_id and sc.status = 'SHARED'
         where sl.post_id = t.post_id and sl.shift_id = t.shift_id and sl.slot_date = d
      loop
        insert into public.task_occurrences (task_id, group_id, occ_date, starts_at, due_at, has_window, assignee_id)
        values (p_task, t.group_id, d, starts, due, win, who)
        on conflict do nothing;
        get diagnostics got = row_count;
        made := made + got;
      end loop;
    end if;
  end loop;
  return made;
end;
$$;
revoke all on function private.generate_task_occurrences(uuid, date, integer) from public, anon, authenticated;

-- A POST_SHIFT task follows the shared schedule: drop waiting occurrences of people who are no longer
-- on that post and shift, then add the missing ones.
create function private.refresh_post_shift_tasks(p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  t record;
begin
  for t in select id, post_id, shift_id from public.tasks
            where group_id = p_group and active and assign_mode = 'POST_SHIFT' loop
    delete from public.task_occurrences o
     where o.task_id = t.id and o.status = 'PENDING' and o.occ_date >= current_date
       and not exists (
         select 1 from public.assignments a
           join public.schedule_slots sl on sl.id = a.slot_id
           join public.schedules sc on sc.id = sl.schedule_id and sc.status = 'SHARED'
          where a.user_id = o.assignee_id and sl.post_id = t.post_id and sl.shift_id = t.shift_id and sl.slot_date = o.occ_date);
    perform private.generate_task_occurrences(t.id, current_date, 14);
  end loop;
end;
$$;
revoke all on function private.refresh_post_shift_tasks(uuid) from public, anon, authenticated;

create function private.on_schedule_shared_tasks()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'SHARED' and old.status is distinct from 'SHARED' then
    perform private.refresh_post_shift_tasks(new.group_id);
  end if;
  return null;
end;
$$;
create trigger schedules_shared_tasks after update of status on public.schedules
  for each row execute function private.on_schedule_shared_tasks();
revoke all on function private.on_schedule_shared_tasks() from public, anon, authenticated;

-- Someone becomes sick or goes on a break: rotating turns move to the next person, fixed assignments
-- are flagged and the creator is warned.
create function private.on_unavailable_tasks()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  o record;
  repl uuid;
  tz text;
begin
  for o in
    select oc.id, oc.task_id, oc.occ_date, oc.group_id, t.assign_mode, t.title, t.created_by
      from public.task_occurrences oc
      join public.tasks t on t.id = oc.task_id
     where oc.assignee_id = new.user_id and oc.status = 'PENDING'
       and oc.starts_at < new.ends_at and oc.due_at > new.starts_at
  loop
    select timezone into tz from public.groups where id = o.group_id;
    repl := null;
    if o.assign_mode = 'ROTATE' then
      -- Free the turn first so the person is not counted for it, then pick the next one.
      update public.task_occurrences set assignee_id = null where id = o.id;
      repl := private.pick_rotation_member(o.task_id, o.occ_date);
      update public.task_occurrences set assignee_id = repl, needs_reassign = repl is null where id = o.id;
      if repl is not null then
        perform private.notify(repl, 'task_assigned', jsonb_build_object('task', o.title, 'date', o.occ_date, 'group_id', o.group_id));
      end if;
    elsif o.assign_mode = 'FIXED' then
      update public.task_occurrences set needs_reassign = true where id = o.id;
    end if;
    if o.created_by is not null and (o.assign_mode = 'FIXED' or (o.assign_mode = 'ROTATE' and repl is null)) then
      perform private.notify(o.created_by, 'task_needs_reassign', jsonb_build_object(
        'task', o.title, 'date', o.occ_date, 'group_id', o.group_id, 'task_id', o.task_id));
    end if;
  end loop;
  return null;
end;
$$;
create trigger member_unavailability_tasks after insert on public.member_unavailability
  for each row execute function private.on_unavailable_tasks();
revoke all on function private.on_unavailable_tasks() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Creating and changing tasks (MANAGE_TASKS)
-- ---------------------------------------------------------------------------
create function private.check_task(
  p_group uuid, p_title text, p_checklist jsonb, p_timing text, p_start date, p_end date, p_rrule text,
  p_mode text, p_assignees uuid[], p_pool uuid[], p_post uuid, p_shift uuid, p_priority text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  item jsonb;
  clean jsonb := '[]'::jsonb;
  n integer := 0;
  bad boolean;
begin
  if p_title is null or char_length(btrim(p_title)) not between 1 and 80 then
    raise exception 'the title must be 1 to 80 characters' using errcode = '22023';
  end if;
  if p_priority not in ('NORMAL', 'HIGH') then
    raise exception 'priority must be normal or high' using errcode = '22023';
  end if;
  if p_timing not in ('ONCE', 'ROUTINE') then
    raise exception 'timing must be once or routine' using errcode = '22023';
  end if;
  if p_start is null then
    raise exception 'choose a start date' using errcode = '22023';
  end if;
  if p_end is not null and p_end < p_start then
    raise exception 'the end date cannot be before the start date' using errcode = '22023';
  end if;
  if p_timing = 'ROUTINE' then
    if p_rrule is null or not private.rrule_is_valid(p_rrule) then
      raise exception 'the routine is not valid' using errcode = '22023';
    end if;
  elsif p_rrule is not null then
    raise exception 'a one-time task has no routine' using errcode = '22023';
  end if;
  if p_mode not in ('FIXED', 'ROTATE', 'POST_SHIFT') then
    raise exception 'unknown assign mode' using errcode = '22023';
  end if;
  if jsonb_typeof(coalesce(p_checklist, '[]'::jsonb)) <> 'array' or jsonb_array_length(coalesce(p_checklist, '[]'::jsonb)) > 30 then
    raise exception 'the checklist can have up to 30 items' using errcode = '22023';
  end if;
  for item in select * from jsonb_array_elements(coalesce(p_checklist, '[]'::jsonb)) loop
    if nullif(btrim(coalesce(item ->> 'text', '')), '') is null or char_length(item ->> 'text') > 200 then
      raise exception 'every checklist item needs 1 to 200 characters' using errcode = '22023';
    end if;
    n := n + 1;
    clean := clean || jsonb_build_array(jsonb_build_object('id', coalesce(nullif(item ->> 'id', ''), 'i' || n), 'text', btrim(item ->> 'text')));
  end loop;
  if p_mode = 'FIXED' and cardinality(p_assignees) = 0 then
    raise exception 'choose at least one person' using errcode = '22023';
  end if;
  if p_mode = 'ROTATE' and cardinality(p_pool) = 0 then
    raise exception 'choose the people who take turns' using errcode = '22023';
  end if;
  if p_mode = 'POST_SHIFT' then
    if not exists (select 1 from public.shifts s where s.id = p_shift and s.post_id = p_post and s.group_id = p_group) then
      raise exception 'choose a post and one of its shifts' using errcode = '22023';
    end if;
  end if;
  select exists (
    select 1 from unnest(coalesce(p_assignees, '{}') || coalesce(p_pool, '{}')) u
     where not exists (select 1 from public.group_members m where m.group_id = p_group and m.user_id = u and m.status = 'ACTIVE')
  ) into bad;
  if bad then
    raise exception 'every person must be an active member of the group' using errcode = '22023';
  end if;
  return clean;
end;
$$;
revoke all on function private.check_task(uuid, text, jsonb, text, date, date, text, text, uuid[], uuid[], uuid, uuid, text)
  from public, anon, authenticated;

create function public.create_task(
  p_group uuid, p_title text, p_description text, p_location text, p_priority text, p_checklist jsonb,
  p_timing text, p_start date, p_end date, p_start_time time, p_end_time time, p_due_time time, p_rrule text,
  p_mode text, p_assignees uuid[], p_pool uuid[], p_post uuid, p_shift uuid,
  p_notify_creator boolean default false, p_attachment text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'MANAGE_TASKS');
  clean jsonb;
  tid uuid;
begin
  clean := private.check_task(p_group, p_title, p_checklist, p_timing, p_start, p_end, p_rrule, p_mode,
                              coalesce(p_assignees, '{}'), coalesce(p_pool, '{}'), p_post, p_shift, coalesce(p_priority, 'NORMAL'));
  if p_attachment is not null and p_attachment not like p_group::text || '/files/%' then
    raise exception 'the attachment must be uploaded for this group' using errcode = '22023';
  end if;
  insert into public.tasks (group_id, title, description, location, priority, checklist, attachment_path, timing,
                            start_date, end_date, start_time, end_time, due_time, rrule, assign_mode, assignee_ids,
                            rotation_pool, post_id, shift_id, notify_creator, created_by)
  values (p_group, btrim(p_title), nullif(btrim(coalesce(p_description, '')), ''), nullif(btrim(coalesce(p_location, '')), ''),
          coalesce(p_priority, 'NORMAL'), clean, p_attachment, p_timing, p_start, p_end, p_start_time, p_end_time, p_due_time,
          case when p_timing = 'ROUTINE' then upper(btrim(p_rrule)) end, p_mode,
          case when p_mode = 'FIXED' then coalesce(p_assignees, '{}') else '{}' end,
          case when p_mode = 'ROTATE' then coalesce(p_pool, '{}') else '{}' end,
          case when p_mode = 'POST_SHIFT' then p_post end, case when p_mode = 'POST_SHIFT' then p_shift end,
          coalesce(p_notify_creator, false), me)
  returning id into tid;
  perform private.generate_task_occurrences(tid, greatest(current_date, p_start), 14);
  -- Tell the people who got an occurrence.
  insert into public.notifications (user_id, type, payload)
  select distinct o.assignee_id, 'task_assigned', jsonb_build_object('task', btrim(p_title), 'task_id', tid, 'group_id', p_group)
    from public.task_occurrences o where o.task_id = tid and o.assignee_id is not null and o.assignee_id <> me;
  perform private.write_audit(p_group, me, 'task.created', 'task', tid, null,
    jsonb_build_object('title', btrim(p_title), 'timing', p_timing, 'mode', p_mode));
  return tid;
end;
$$;

create function public.update_task(
  p_task uuid, p_title text, p_description text, p_location text, p_priority text, p_checklist jsonb,
  p_start date, p_end date, p_start_time time, p_end_time time, p_due_time time, p_rrule text,
  p_mode text, p_assignees uuid[], p_pool uuid[], p_post uuid, p_shift uuid, p_notify_creator boolean default false
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.tasks;
  me uuid;
  clean jsonb;
begin
  select * into t from public.tasks where id = p_task;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(t.group_id, 'MANAGE_TASKS');
  clean := private.check_task(t.group_id, p_title, p_checklist, t.timing, p_start, p_end, case when t.timing = 'ROUTINE' then p_rrule end,
                              p_mode, coalesce(p_assignees, '{}'), coalesce(p_pool, '{}'), p_post, p_shift, coalesce(p_priority, 'NORMAL'));
  update public.tasks set
    title = btrim(p_title), description = nullif(btrim(coalesce(p_description, '')), ''),
    location = nullif(btrim(coalesce(p_location, '')), ''), priority = coalesce(p_priority, 'NORMAL'), checklist = clean,
    start_date = p_start, end_date = p_end, start_time = p_start_time, end_time = p_end_time, due_time = p_due_time,
    rrule = case when t.timing = 'ROUTINE' then upper(btrim(p_rrule)) end, assign_mode = p_mode,
    assignee_ids = case when p_mode = 'FIXED' then coalesce(p_assignees, '{}') else '{}' end,
    rotation_pool = case when p_mode = 'ROTATE' then coalesce(p_pool, '{}') else '{}' end,
    post_id = case when p_mode = 'POST_SHIFT' then p_post end, shift_id = case when p_mode = 'POST_SHIFT' then p_shift end,
    notify_creator = coalesce(p_notify_creator, false)
   where id = p_task;
  -- The future of the task is generated again; what was done stays as history.
  delete from public.task_occurrences where task_id = p_task and status <> 'DONE' and occ_date >= current_date;
  perform private.generate_task_occurrences(p_task, greatest(current_date, p_start), 14);
  perform private.write_audit(t.group_id, me, 'task.updated', 'task', p_task, null, jsonb_build_object('title', btrim(p_title)));
end;
$$;

create function public.set_task_active(p_task uuid, p_active boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.tasks;
  me uuid;
begin
  select * into t from public.tasks where id = p_task;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(t.group_id, 'MANAGE_TASKS');
  update public.tasks set active = coalesce(p_active, true) where id = p_task;
  if p_active then
    perform private.generate_task_occurrences(p_task, greatest(current_date, t.start_date), 14);
  else
    delete from public.task_occurrences where task_id = p_task and status <> 'DONE' and occ_date >= current_date;
  end if;
  perform private.write_audit(t.group_id, me, case when p_active then 'task.resumed' else 'task.paused' end, 'task', p_task, null, null);
end;
$$;

create function public.delete_task(p_task uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.tasks;
  me uuid;
begin
  select * into t from public.tasks where id = p_task;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(t.group_id, 'MANAGE_TASKS');
  delete from public.tasks where id = p_task;
  perform private.write_audit(t.group_id, me, 'task.deleted', 'task', p_task, jsonb_build_object('title', t.title), null);
end;
$$;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------
create function public.task_preview(p_task uuid, p_count integer default 10)
returns setof date
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  t public.tasks;
begin
  select * into t from public.tasks where id = p_task;
  if not found or not private.is_member(t.group_id, auth.uid()) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if t.timing = 'ONCE' then
    return query select t.start_date;
  else
    return query select * from public.routine_next_dates(t.rrule, t.start_date, t.end_date, '{}', current_date, p_count);
  end if;
end;
$$;

-- The tasks of a group. Leaders also get the progress numbers.
create function public.list_tasks(p_group uuid)
returns table (
  id uuid, title text, description text, location text, priority text, checklist jsonb, attachment_path text,
  timing text, start_date date, end_date date, start_time time, end_time time, due_time time, rrule text,
  assign_mode text, assignee_ids uuid[], rotation_pool uuid[], post_id uuid, shift_id uuid,
  notify_creator boolean, active boolean, created_by uuid,
  done_count integer, pending_count integer, overdue_count integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
  leader boolean := private.has_permission(p_group, me, 'MANAGE_TASKS');
begin
  return query
    select t.id, t.title, t.description, t.location, t.priority, t.checklist, t.attachment_path, t.timing,
           t.start_date, t.end_date, t.start_time, t.end_time, t.due_time, t.rrule, t.assign_mode,
           t.assignee_ids, t.rotation_pool, t.post_id, t.shift_id, t.notify_creator, t.active, t.created_by,
           case when leader then (select count(*)::integer from public.task_occurrences o where o.task_id = t.id and o.status = 'DONE') end,
           case when leader then (select count(*)::integer from public.task_occurrences o where o.task_id = t.id and o.status = 'PENDING' and o.due_at >= now()) end,
           case when leader then (select count(*)::integer from public.task_occurrences o where o.task_id = t.id and o.status <> 'DONE' and o.due_at < now()) end
      from public.tasks t
     where t.group_id = p_group
     order by t.active desc, t.created_at desc;
end;
$$;

-- My tasks across all groups.
create function public.my_tasks(p_from date, p_to date)
returns table (
  id uuid, task_id uuid, group_id uuid, group_name text, title text, description text, location text,
  priority text, checklist jsonb, attachment_path text, occ_date date, starts_at timestamptz, due_at timestamptz,
  status text, is_overdue boolean, checklist_state jsonb, note text, photo_path text, completed_at timestamptz,
  due_local text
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
    select o.id, o.task_id, o.group_id, g.name, t.title, t.description, t.location, t.priority, t.checklist,
           t.attachment_path, o.occ_date, o.starts_at, o.due_at, o.status, (o.status <> 'DONE' and o.due_at < now()),
           o.checklist_state, o.note, o.photo_path, o.completed_at,
           to_char(o.due_at at time zone g.timezone, 'HH24:MI')
      from public.task_occurrences o
      join public.tasks t on t.id = o.task_id
      join public.groups g on g.id = o.group_id
     where o.assignee_id = me and o.occ_date between p_from and p_to
     order by o.due_at, t.title;
end;
$$;

-- Done / pending / overdue per occurrence and per member (leaders).
create function public.task_progress(p_task uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  t public.tasks;
begin
  select * into t from public.tasks where id = p_task;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  perform private.require_permission(t.group_id, 'MANAGE_TASKS');
  return jsonb_build_object(
    'task', t.title,
    'occurrences', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', o.id, 'date', o.occ_date, 'assignee_id', o.assignee_id, 'assignee', p.display_name,
        'status', o.status, 'overdue', (o.status <> 'DONE' and o.due_at < now()), 'needs_reassign', o.needs_reassign,
        'completed_at', o.completed_at, 'note', o.note) order by o.occ_date, p.display_name)
        from public.task_occurrences o left join public.profiles p on p.id = o.assignee_id
       where o.task_id = p_task), '[]'::jsonb),
    'members', coalesce((
      select jsonb_agg(jsonb_build_object(
        'user_id', x.user_id, 'name', x.name, 'done', x.done, 'pending', x.pending, 'overdue', x.overdue) order by x.name)
        from (
          select o.assignee_id as user_id, p.display_name as name,
                 count(*) filter (where o.status = 'DONE')::integer as done,
                 count(*) filter (where o.status <> 'DONE' and o.due_at >= now())::integer as pending,
                 count(*) filter (where o.status <> 'DONE' and o.due_at < now())::integer as overdue
            from public.task_occurrences o join public.profiles p on p.id = o.assignee_id
           where o.task_id = p_task group by o.assignee_id, p.display_name) x), '[]'::jsonb));
end;
$$;

-- One person's tasks in a group, or everybody's totals (leaders).
create function public.group_task_progress(p_group uuid)
returns table (user_id uuid, display_name text, done integer, pending integer, overdue integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_permission(p_group, 'MANAGE_TASKS');
  return query
    select o.assignee_id, p.display_name,
           (count(*) filter (where o.status = 'DONE'))::integer,
           (count(*) filter (where o.status <> 'DONE' and o.due_at >= now()))::integer,
           (count(*) filter (where o.status <> 'DONE' and o.due_at < now()))::integer
      from public.task_occurrences o join public.profiles p on p.id = o.assignee_id
     where o.group_id = p_group
     group by o.assignee_id, p.display_name
     order by p.display_name;
end;
$$;

-- ---------------------------------------------------------------------------
-- Doing a task
-- ---------------------------------------------------------------------------
create function public.complete_task_occurrence(
  p_occurrence uuid, p_checked text[] default '{}', p_note text default null, p_photo_path text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  o public.task_occurrences;
  t public.tasks;
  late boolean;
begin
  select * into o from public.task_occurrences where id = p_occurrence;
  if not found or me is null or o.assignee_id is distinct from me then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select * into t from public.tasks where id = o.task_id;
  if o.status = 'DONE' then
    raise exception 'this task is already done' using errcode = '22023';
  end if;
  if exists (
    select 1 from unnest(coalesce(p_checked, '{}')) c
     where not exists (select 1 from jsonb_array_elements(t.checklist) i where i ->> 'id' = c)
  ) then
    raise exception 'unknown checklist item' using errcode = '22023';
  end if;
  if p_note is not null and char_length(p_note) > 1000 then
    raise exception 'the note is too long' using errcode = '22023';
  end if;
  if p_photo_path is not null and p_photo_path not like o.group_id::text || '/photos/' || me::text || '/%' then
    raise exception 'the photo must be your own upload for this group' using errcode = '22023';
  end if;
  late := o.due_at < now();
  update public.task_occurrences
     set status = 'DONE', completed_at = now(), checklist_state = to_jsonb(coalesce(p_checked, '{}')),
         note = nullif(btrim(coalesce(p_note, '')), ''), photo_path = p_photo_path, needs_reassign = false
   where id = p_occurrence;
  if t.notify_creator and t.created_by is not null and t.created_by <> me then
    perform private.notify(t.created_by, 'task_done', jsonb_build_object(
      'task', t.title, 'task_id', t.id, 'group_id', o.group_id, 'date', o.occ_date, 'late', late,
      'by', (select display_name from public.profiles where id = me)));
  end if;
  perform private.write_audit(o.group_id, me, 'task.completed', 'task', o.task_id, null,
    jsonb_build_object('date', o.occ_date, 'late', late));
end;
$$;

create function public.reopen_task_occurrence(p_occurrence uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.task_occurrences;
  me uuid;
begin
  select * into o from public.task_occurrences where id = p_occurrence;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(o.group_id, 'MANAGE_TASKS');
  update public.task_occurrences
     set status = 'PENDING', completed_at = null, checklist_state = '[]'::jsonb
   where id = p_occurrence;
  if o.assignee_id is not null then
    perform private.notify(o.assignee_id, 'task_reopened', jsonb_build_object('task_id', o.task_id, 'group_id', o.group_id, 'date', o.occ_date));
  end if;
  perform private.write_audit(o.group_id, me, 'task.reopened', 'task', o.task_id, null, jsonb_build_object('date', o.occ_date));
end;
$$;

-- A leader gives a flagged occurrence to somebody else.
create function public.reassign_task_occurrence(p_occurrence uuid, p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.task_occurrences;
  me uuid;
begin
  select * into o from public.task_occurrences where id = p_occurrence;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(o.group_id, 'MANAGE_TASKS');
  if o.status = 'DONE' then
    raise exception 'this task is already done' using errcode = '22023';
  end if;
  if not exists (select 1 from public.group_members m where m.group_id = o.group_id and m.user_id = p_user and m.status = 'ACTIVE') then
    raise exception 'that person is not an active member of this group' using errcode = '22023';
  end if;
  if exists (select 1 from public.task_occurrences x where x.task_id = o.task_id and x.occ_date = o.occ_date and x.assignee_id = p_user and x.id <> o.id) then
    raise exception 'that person already has this task that day' using errcode = '22023';
  end if;
  update public.task_occurrences set assignee_id = p_user, needs_reassign = false where id = p_occurrence;
  perform private.notify(p_user, 'task_assigned', jsonb_build_object(
    'task', (select title from public.tasks where id = o.task_id), 'task_id', o.task_id, 'group_id', o.group_id, 'date', o.occ_date));
  perform private.write_audit(o.group_id, me, 'task.reassigned', 'task', o.task_id, null, jsonb_build_object('date', o.occ_date, 'to', p_user));
end;
$$;

-- ---------------------------------------------------------------------------
-- The job (every 5 minutes): generate ahead, mark overdue, remind before the deadline
-- ---------------------------------------------------------------------------
create function private.run_task_jobs(p_now timestamptz default now())
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  tk record;
  o record;
  n integer := 0;
begin
  for tk in select id from public.tasks where active loop
    n := n + private.generate_task_occurrences(tk.id, (p_now at time zone 'UTC')::date - 1, 15);
  end loop;
  for o in
    update public.task_occurrences set status = 'OVERDUE'
     where status = 'PENDING' and due_at < p_now and assignee_id is not null
    returning id, assignee_id, task_id, group_id, occ_date
  loop
    perform private.notify(o.assignee_id, 'task_overdue', jsonb_build_object(
      'task', (select title from public.tasks where id = o.task_id), 'task_id', o.task_id, 'group_id', o.group_id, 'date', o.occ_date));
  end loop;
  -- An hour before a task that has a deadline time.
  for o in
    select oc.id, oc.assignee_id, oc.task_id, oc.group_id, oc.occ_date, oc.due_at, t.title
      from public.task_occurrences oc
      join public.tasks t on t.id = oc.task_id and (t.due_time is not null or t.end_time is not null)
     where oc.status = 'PENDING' and oc.assignee_id is not null
       and oc.due_at > p_now and oc.due_at <= p_now + interval '1 hour'
       and not exists (select 1 from public.task_reminders r where r.occurrence_id = oc.id)
  loop
    insert into public.task_reminders (occurrence_id) values (o.id);
    perform private.notify(o.assignee_id, 'task_reminder', jsonb_build_object(
      'task', o.title, 'task_id', o.task_id, 'group_id', o.group_id, 'date', o.occ_date, 'due_at', o.due_at));
    n := n + 1;
  end loop;
  return n;
end;
$$;
revoke all on function private.run_task_jobs(timestamptz) from public, anon, authenticated;

do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('task-jobs', '*/5 * * * *', 'select private.run_task_jobs()');
  end if;
end
$$;

-- ===========================================================================
-- Scheduling knows about tasks (HAS_TASK in the picker, a small penalty in auto-fill)
-- ===========================================================================
create or replace function public.get_slot_candidates(p_slot uuid, p_group uuid default null)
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
             exists (select 1 from public.assignments a where a.slot_id = p_slot and a.user_id = m.user_id) as here,
             exists (select 1 from public.task_occurrences oc
                      where oc.assignee_id = m.user_id and oc.has_window and oc.status <> 'DONE'
                        and oc.starts_at < sl.ends_at and oc.due_at > sl.starts_at) as has_task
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
             when c.has_task then 'HAS_TASK'
             else 'AVAILABLE'
           end,
           c.problems,
           (select count(*)::integer from public.assignments a where a.schedule_id = sch.id and a.user_id = c.user_id)
      from c
     order by 5, c.display_name;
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
                       pg_temp.af_elig, pg_temp.af_rot, pg_temp.af_out, pg_temp.af_task;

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

  -- Tasks with a time window the people already have (counted as a small penalty, not a block).
  create temp table af_task on commit drop as
    select o.assignee_id as user_id, o.starts_at, o.due_at as ends_at
      from public.task_occurrences o
     where o.assignee_id in (select user_id from pg_temp.af_members)
       and o.has_window and o.status <> 'DONE'
       and o.due_at > sch.start_date::timestamptz - interval '2 days'
       and o.starts_at < (sch.end_date + 2)::timestamptz;
  create index on pg_temp.af_task (user_id, starts_at);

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
               coalesce(b.consec, false) as consec, b.last_end,
               exists (select 1 from pg_temp.af_task k where k.user_id = e.user_id and k.starts_at < cur.ends_at and k.ends_at > cur.starts_at) as has_task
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
              + (case when c.has_task then 20 else 0 end)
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
  public.create_task(uuid, text, text, text, text, jsonb, text, date, date, time, time, time, text, text, uuid[], uuid[], uuid, uuid, boolean, text),
  public.update_task(uuid, text, text, text, text, jsonb, date, date, time, time, time, text, text, uuid[], uuid[], uuid, uuid, boolean),
  public.set_task_active(uuid, boolean),
  public.delete_task(uuid),
  public.task_preview(uuid, integer),
  public.list_tasks(uuid),
  public.my_tasks(date, date),
  public.task_progress(uuid),
  public.group_task_progress(uuid),
  public.complete_task_occurrence(uuid, text[], text, text),
  public.reopen_task_occurrence(uuid),
  public.reassign_task_occurrence(uuid, uuid),
  public.get_slot_candidates(uuid, uuid),
  public.auto_fill_schedule(uuid, jsonb)
  from public, anon;
grant execute on function
  public.create_task(uuid, text, text, text, text, jsonb, text, date, date, time, time, time, text, text, uuid[], uuid[], uuid, uuid, boolean, text),
  public.update_task(uuid, text, text, text, text, jsonb, date, date, time, time, time, text, text, uuid[], uuid[], uuid, uuid, boolean),
  public.set_task_active(uuid, boolean),
  public.delete_task(uuid),
  public.task_preview(uuid, integer),
  public.list_tasks(uuid),
  public.my_tasks(date, date),
  public.task_progress(uuid),
  public.group_task_progress(uuid),
  public.complete_task_occurrence(uuid, text[], text, text),
  public.reopen_task_occurrence(uuid),
  public.reassign_task_occurrence(uuid, uuid),
  public.get_slot_candidates(uuid, uuid),
  public.auto_fill_schedule(uuid, jsonb)
  to authenticated;
