-- Owner request: a task is created first (what and when) and the people are chosen afterwards, on
-- the task itself. A task with nobody yet is allowed; it simply has no days to do until people are
-- assigned (assigning generates the days).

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
  -- The future of the task is generated again; what was done stays as history.
  delete from public.task_occurrences where task_id = p_task and status <> 'DONE' and occ_date >= current_date;
  perform private.generate_task_occurrences(p_task, greatest(current_date, p_start), 14);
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
