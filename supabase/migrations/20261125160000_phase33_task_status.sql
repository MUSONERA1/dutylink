-- Owner request: the leader can see the tasks that were assigned, and for each one whether it was
-- sent to the people or shared with the group, and whether the people accepted it. A person who is
-- given days of a task accepts them (and the leader who made the task is told).

alter table public.task_occurrences
  add column sent_at         timestamptz,  -- the person was told (shared with the people)
  add column shared_group_at timestamptz,  -- posted in the group chat
  add column accepted_at     timestamptz;  -- the person accepted it

-- The tasks of a person now carry whether they accepted each day.
drop function public.my_tasks(date, date);
create function public.my_tasks(p_from date, p_to date)
returns table (
  id uuid, task_id uuid, group_id uuid, group_name text, title text, description text, location text,
  priority text, checklist jsonb, attachment_path text, occ_date date, starts_at timestamptz, due_at timestamptz,
  status text, is_overdue boolean, checklist_state jsonb, note text, photo_path text, completed_at timestamptz,
  due_local text, accepted_at timestamptz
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
           to_char(o.due_at at time zone g.timezone, 'HH24:MI'), o.accepted_at
      from public.task_occurrences o
      join public.tasks t on t.id = o.task_id
      join public.groups g on g.id = o.group_id
     where o.assignee_id = me and o.occ_date between p_from and p_to
     order by o.due_at, t.title;
end;
$$;
revoke all on function public.my_tasks(date, date) from public, anon;
grant execute on function public.my_tasks(date, date) to authenticated;

-- The person accepts the days of a task given to them.
create function public.accept_task_days(p_task uuid, p_from date, p_to date)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  t public.tasks;
  n integer;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  select * into t from public.tasks where id = p_task;
  if not found or not exists (
    select 1 from public.task_occurrences o
     where o.task_id = p_task and o.assignee_id = me and o.occ_date between p_from and p_to
  ) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  update public.task_occurrences set accepted_at = now()
   where task_id = p_task and assignee_id = me and occ_date between p_from and p_to
     and accepted_at is null and status <> 'DONE';
  get diagnostics n = row_count;
  if n > 0 and t.created_by is not null and t.created_by <> me then
    perform private.notify(t.created_by, 'task_accepted', jsonb_build_object(
      'task', t.title, 'task_id', p_task, 'group_id', t.group_id, 'days', n,
      'name', (select display_name from public.profiles where id = me)));
  end if;
  return n;
end;
$$;
revoke all on function public.accept_task_days(uuid, date, date) from public, anon;
grant execute on function public.accept_task_days(uuid, date, date) to authenticated;

-- The days of a task in a period, with the people on each and where each one stands.
create or replace function public.task_days(p_task uuid, p_from date, p_to date)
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
           coalesce((select jsonb_agg(jsonb_build_object(
                        'id', o.assignee_id, 'name', pr.display_name, 'status', o.status,
                        'sent', o.sent_at is not null, 'group', o.shared_group_at is not null,
                        'accepted', o.accepted_at is not null)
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

-- Sharing now remembers what was shared: the people were told, or the group chat got it.
create or replace function public.share_task_days(p_task uuid, p_from date, p_to date, p_group boolean, p_people boolean)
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
      update public.task_occurrences set shared_group_at = now()
       where task_id = p_task and occ_date between p_from and p_to and assignee_id is not null;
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
    update public.task_occurrences set sent_at = now()
     where task_id = p_task and occ_date between p_from and p_to and assignee_id is not null;
  end if;
  perform private.write_audit(t.group_id, me, 'task.days_shared', 'task', p_task, null,
    jsonb_build_object('group', coalesce(p_group, false), 'people', coalesce(p_people, false)));
end;
$$;

-- The tasks that have people assigned (from last week on), with where they stand.
create function public.list_task_assignments(p_group uuid)
returns table (
  task_id uuid, title text, timing text, rrule text, first_day date, last_day date, days integer,
  total integer, sent integer, shared_group integer, accepted integer, done integer, people jsonb
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_permission(p_group, 'MANAGE_TASKS');
  return query
    select t.id, t.title, t.timing, t.rrule, min(o.occ_date), max(o.occ_date),
           count(distinct o.occ_date)::integer, count(*)::integer,
           count(o.sent_at)::integer, count(o.shared_group_at)::integer, count(o.accepted_at)::integer,
           (count(*) filter (where o.status = 'DONE'))::integer,
           (select jsonb_agg(jsonb_build_object(
                     'id', x.uid, 'name', x.name, 'total', x.total, 'accepted', x.acc, 'sent', x.snt)
                   order by x.name)
              from (
                select o2.assignee_id as uid, pr.display_name as name, count(*) as total,
                       count(o2.accepted_at) as acc, count(o2.sent_at) as snt
                  from public.task_occurrences o2
                  join public.profiles pr on pr.id = o2.assignee_id
                 where o2.task_id = t.id and o2.assignee_id is not null and o2.occ_date >= current_date - 7
                 group by o2.assignee_id, pr.display_name
              ) x)
      from public.tasks t
      join public.task_occurrences o on o.task_id = t.id and o.assignee_id is not null
                                    and o.occ_date >= current_date - 7
     where t.group_id = p_group
     group by t.id, t.title, t.timing, t.rrule
     order by min(o.occ_date), t.title;
end;
$$;
revoke all on function public.list_task_assignments(uuid) from public, anon;
grant execute on function public.list_task_assignments(uuid) to authenticated;
