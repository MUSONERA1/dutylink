-- Owner request: a task is created (what, and once or by a routine), then assigned on its own page:
-- for a daily or routine task the scheduler picks a day (or a whole week), places one or more
-- people on each day by hand or automatically, confirms and saves, and shares it with the group,
-- with each person, or both. A one-time task is assigned the same way for its one day.

alter table public.tasks drop constraint tasks_assign_mode_check;
alter table public.tasks add constraint tasks_assign_mode_check
  check (assign_mode in ('FIXED', 'ROTATE', 'POST_SHIFT', 'PER_DAY'));

create or replace function private.generate_task_occurrences(p_task uuid, p_from date, p_days integer default 14)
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

    if t.assign_mode = 'PER_DAY' then
      null; -- the scheduler places people day by day
    elsif t.assign_mode = 'FIXED' then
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

create or replace function private.check_task(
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
  if p_mode not in ('FIXED', 'ROTATE', 'POST_SHIFT', 'PER_DAY') then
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


create or replace function public.update_task(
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
  -- The future of the task is generated again; what was done stays as history. A task whose people
  -- were placed day by day keeps those days.
  if p_mode <> 'PER_DAY' then
    delete from public.task_occurrences where task_id = p_task and status <> 'DONE' and occ_date >= current_date;
    perform private.generate_task_occurrences(p_task, greatest(current_date, p_start), 14);
  end if;
  -- Share: everybody who is newly given the task is told (t still holds the old people).
  if p_mode = 'FIXED' then
    perform private.notify(x.u, 'task_assigned', jsonb_build_object('task', btrim(p_title), 'task_id', p_task, 'group_id', t.group_id))
      from (
        select distinct o.assignee_id as u from public.task_occurrences o
         where o.task_id = p_task and o.assignee_id is not null and not (o.assignee_id = any (t.assignee_ids))
      ) x;
  end if;
  perform private.write_audit(t.group_id, me, 'task.updated', 'task', p_task, null, jsonb_build_object('title', btrim(p_title)));
end;
$$;

-- One day of a task for one person (the same times as the generated days).
create function private.make_occurrence(t public.tasks, d date, who uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  tz text;
  starts timestamptz;
  due timestamptz;
  win boolean := t.start_time is not null and t.end_time is not null;
begin
  select timezone into tz from public.groups where id = t.group_id;
  starts := (d + coalesce(t.start_time, time '00:00'))::timestamp at time zone tz;
  due := case
    when t.due_time is not null then (d + t.due_time)::timestamp at time zone tz
    when t.end_time is not null then (d + case when t.end_time <= coalesce(t.start_time, time '00:00') then 1 else 0 end + t.end_time)::timestamp at time zone tz
    else ((d + 1)::timestamp at time zone tz) - interval '1 minute' end;
  insert into public.task_occurrences (task_id, group_id, occ_date, starts_at, due_at, has_window, assignee_id, needs_reassign)
  values (t.id, t.group_id, d, starts, due, win, who, private.is_off_on(who, d, tz))
  on conflict do nothing;
end;
$$;
revoke all on function private.make_occurrence(public.tasks, date, uuid) from public, anon, authenticated;

-- The days of a task in a period, with the people placed on each. A routine gives the days its rule
-- falls on; a one-time task gives its one day.
create function public.task_days(p_task uuid, p_from date, p_to date)
returns table (day date, users jsonb)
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
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 62 then
    raise exception 'choose a period of up to 62 days' using errcode = '22023';
  end if;
  return query
    select d.x,
           coalesce((select jsonb_agg(jsonb_build_object('id', o.assignee_id, 'name', pr.display_name, 'status', o.status)
                                      order by pr.display_name)
                       from public.task_occurrences o
                       join public.profiles pr on pr.id = o.assignee_id
                      where o.task_id = t.id and o.occ_date = d.x and o.assignee_id is not null), '[]'::jsonb)
      from (
        select t.start_date as x where t.timing = 'ONCE' and t.start_date between p_from and p_to
        union all
        select r from public.routine_dates(t.rrule, t.start_date, t.end_date, '{}', greatest(p_from, t.start_date), p_to) r
         where t.timing = 'ROUTINE'
      ) d
     order by d.x;
end;
$$;
revoke all on function public.task_days(uuid, date, date) from public, anon;
grant execute on function public.task_days(uuid, date, date) to authenticated;

-- Saves the people of each given day (the scheduler confirmed the draft). Days not listed are left as
-- they are; a day listed with nobody is emptied (what was already done stays as history).
create function public.save_task_days(p_task uuid, p_days jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.tasks;
  me uuid;
  e jsonb;
  d date;
  users uuid[];
  u uuid;
  n integer := 0;
begin
  select * into t from public.tasks where id = p_task;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(t.group_id, 'MANAGE_TASKS');
  if jsonb_typeof(p_days) <> 'array' or jsonb_array_length(p_days) > 62 then
    raise exception 'give up to 62 days' using errcode = '22023';
  end if;
  for e in select * from jsonb_array_elements(p_days) loop
    d := (e ->> 'date')::date;
    users := coalesce(array(select jsonb_array_elements_text(coalesce(e -> 'users', '[]'::jsonb))::uuid), '{}');
    if cardinality(users) > 100 then
      raise exception 'too many people on one day' using errcode = '22023';
    end if;
    if not (
      (t.timing = 'ONCE' and d = t.start_date)
      or (t.timing = 'ROUTINE' and exists (
            select 1 from public.routine_dates(t.rrule, t.start_date, t.end_date, '{}', d, d)))
    ) then
      raise exception '% is not a day of this task', d using errcode = '22023';
    end if;
    foreach u in array users loop
      if not exists (select 1 from public.group_members m where m.group_id = t.group_id and m.user_id = u and m.status = 'ACTIVE') then
        raise exception 'every person must be an active member of the group' using errcode = '22023';
      end if;
    end loop;
    delete from public.task_occurrences o
     where o.task_id = p_task and o.occ_date = d and o.status <> 'DONE'
       and (o.assignee_id is null or not (o.assignee_id = any (users)));
    foreach u in array users loop
      perform private.make_occurrence(t, d, u);
      n := n + 1;
    end loop;
  end loop;
  update public.tasks set assign_mode = 'PER_DAY', assignee_ids = '{}', rotation_pool = '{}' where id = p_task;
  perform private.write_audit(t.group_id, me, 'task.days_saved', 'task', p_task, null,
    jsonb_build_object('days', jsonb_array_length(p_days)));
  return n;
end;
$$;
revoke all on function public.save_task_days(uuid, jsonb) from public, anon;
grant execute on function public.save_task_days(uuid, jsonb) to authenticated;

-- A suggestion for the days of a period: fair turns among the active members (or the given people),
-- skipping anyone who is away that day; whoever served least lately goes first. Nothing is saved.
create function public.suggest_task_days(
  p_task uuid, p_from date, p_to date, p_per_day integer default 1, p_people uuid[] default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  t public.tasks;
  tz text;
  load jsonb := '{}'::jsonb;
  d record;
  picked uuid[];
  u uuid;
  result jsonb := '[]'::jsonb;
begin
  select * into t from public.tasks where id = p_task;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  perform private.require_permission(t.group_id, 'MANAGE_TASKS');
  if p_per_day is null or p_per_day not between 1 and 50 then
    raise exception 'between 1 and 50 people a day' using errcode = '22023';
  end if;
  if p_to < p_from or p_to - p_from > 62 then
    raise exception 'choose a period of up to 62 days' using errcode = '22023';
  end if;
  select timezone into tz from public.groups where id = t.group_id;
  select coalesce(jsonb_object_agg(assignee_id::text, c), '{}'::jsonb) into load
    from (select assignee_id, count(*) as c from public.task_occurrences
           where task_id = p_task and assignee_id is not null
             and occ_date >= p_from - 60 and occ_date < p_from
           group by assignee_id) x;
  for d in select * from public.task_days(p_task, p_from, p_to) loop
    select coalesce(array_agg(m.user_id order by coalesce((load ->> m.user_id::text)::int, 0), pr.display_name, m.user_id), '{}')
      into picked
      from (
        select gm.user_id from public.group_members gm
         where gm.group_id = t.group_id and gm.status = 'ACTIVE'
           and (p_people is null or gm.user_id = any (p_people))
           and not private.is_off_on(gm.user_id, d.day, tz)
      ) m join public.profiles pr on pr.id = m.user_id;
    picked := picked[1:p_per_day];
    foreach u in array coalesce(picked, '{}') loop
      load := jsonb_set(load, array[u::text], to_jsonb(coalesce((load ->> u::text)::int, 0) + 1));
    end loop;
    result := result || jsonb_build_array(jsonb_build_object('date', d.day, 'users', to_jsonb(coalesce(picked, '{}'))));
  end loop;
  return result;
end;
$$;
revoke all on function public.suggest_task_days(uuid, date, date, integer, uuid[]) from public, anon;
grant execute on function public.suggest_task_days(uuid, date, date, integer, uuid[]) to authenticated;

-- Shares the saved days of a period: with the group (one message in its chat), with each person
-- (a notification with their days), or both.
create function public.share_task_days(p_task uuid, p_from date, p_to date, p_group boolean, p_people boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.tasks;
  me uuid;
  lines text;
  r record;
begin
  select * into t from public.tasks where id = p_task;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(t.group_id, 'MANAGE_TASKS');
  if not coalesce(p_group, false) and not coalesce(p_people, false) then
    raise exception 'choose the group, the people, or both' using errcode = '22023';
  end if;
  if coalesce(p_group, false) then
    select string_agg(l, E'\n' order by dd) into lines
      from (
        select o.occ_date as dd,
               to_char(o.occ_date, 'Dy DD Mon') || ': ' || string_agg(pr.display_name, ', ' order by pr.display_name) as l
          from public.task_occurrences o
          join public.profiles pr on pr.id = o.assignee_id
         where o.task_id = p_task and o.occ_date between p_from and p_to
         group by o.occ_date
      ) q;
    if lines is not null then
      perform private.add_system_message(private.ensure_group_conversation(t.group_id),
        E'\U0001F4CB ' || t.title || E'\n' || lines);
    end if;
  end if;
  if coalesce(p_people, false) then
    for r in
      select o.assignee_id as uid, array_agg(o.occ_date order by o.occ_date) as dates
        from public.task_occurrences o
       where o.task_id = p_task and o.occ_date between p_from and p_to and o.assignee_id is not null
         and o.assignee_id <> me
       group by o.assignee_id
    loop
      perform private.notify(r.uid, 'task_week', jsonb_build_object(
        'task', t.title, 'task_id', p_task, 'group_id', t.group_id, 'dates', to_jsonb(r.dates)));
    end loop;
  end if;
  perform private.write_audit(t.group_id, me, 'task.days_shared', 'task', p_task, null,
    jsonb_build_object('group', coalesce(p_group, false), 'people', coalesce(p_people, false)));
end;
$$;
revoke all on function public.share_task_days(uuid, date, date, boolean, boolean) from public, anon;
grant execute on function public.share_task_days(uuid, date, date, boolean, boolean) to authenticated;
