-- Owner request: a task that is done every day reminds the people it is assigned to every day,
-- not only an hour before a deadline. Each morning (from 06:00 in the group's time) every person
-- with a pending day of a task gets one "task today" notification, whether the task was shared
-- with the group or given to them directly.

create table public.task_day_reminders (
  occurrence_id uuid primary key references public.task_occurrences (id) on delete cascade,
  sent_at       timestamptz not null default now()
);
alter table public.task_day_reminders enable row level security;
revoke all on public.task_day_reminders from anon, authenticated;

create or replace function private.run_task_jobs(p_now timestamptz default now())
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
  -- The morning of the day: "you have this task today".
  for o in
    select oc.id, oc.assignee_id, oc.task_id, oc.group_id, oc.occ_date, t.title
      from public.task_occurrences oc
      join public.tasks t on t.id = oc.task_id and t.active
      join public.groups g on g.id = oc.group_id
     where oc.status = 'PENDING' and oc.assignee_id is not null
       and oc.occ_date = (p_now at time zone g.timezone)::date
       and (p_now at time zone g.timezone)::time >= time '06:00'
       and not exists (select 1 from public.task_day_reminders r where r.occurrence_id = oc.id)
  loop
    insert into public.task_day_reminders (occurrence_id) values (o.id);
    perform private.notify(o.assignee_id, 'task_today', jsonb_build_object(
      'task', o.title, 'task_id', o.task_id, 'group_id', o.group_id, 'date', o.occ_date));
    n := n + 1;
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
