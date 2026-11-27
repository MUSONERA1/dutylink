-- Owner request: when the next period of a task is scheduled, the same people are not simply put on
-- the same days again: people who were left out last time come first. The suggestion for a period
-- picks, for each day, the person
--   1. placed fewest times in this suggestion so far (everybody takes a turn before anybody repeats),
--   2. who was not on the task in the period just before (left-out people have priority),
--   3. who served least in the last 60 days,
--   4. who served longest ago (never served first), then by name.
-- Anyone away that day is skipped. Nothing is saved: the scheduler can still change every day.

create or replace function public.suggest_task_days(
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
  span integer;
  picked_now jsonb := '{}'::jsonb;
  recent jsonb;
  load jsonb;
  last_on jsonb;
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
  span := greatest(7, p_to - p_from + 1);
  select coalesce(jsonb_object_agg(assignee_id::text, 1), '{}'::jsonb) into recent
    from (select distinct assignee_id from public.task_occurrences
           where task_id = p_task and assignee_id is not null
             and occ_date >= p_from - span and occ_date < p_from) x;
  select coalesce(jsonb_object_agg(assignee_id::text, c), '{}'::jsonb) into load
    from (select assignee_id, count(*) as c from public.task_occurrences
           where task_id = p_task and assignee_id is not null
             and occ_date >= p_from - 60 and occ_date < p_from
           group by assignee_id) x;
  select coalesce(jsonb_object_agg(assignee_id::text, last_day), '{}'::jsonb) into last_on
    from (select assignee_id, max(occ_date) as last_day from public.task_occurrences
           where task_id = p_task and assignee_id is not null and occ_date < p_from
           group by assignee_id) x;
  for d in select * from public.task_days(p_task, p_from, p_to) loop
    select coalesce(array_agg(m.user_id order by
             coalesce((picked_now ->> m.user_id::text)::int, 0),
             coalesce((recent ->> m.user_id::text)::int, 0),
             coalesce((load ->> m.user_id::text)::int, 0),
             coalesce(last_on ->> m.user_id::text, '0000-00-00'),
             pr.display_name, m.user_id), '{}')
      into picked
      from (
        select gm.user_id from public.group_members gm
         where gm.group_id = t.group_id and gm.status = 'ACTIVE'
           and (p_people is null or gm.user_id = any (p_people))
           and not private.is_off_on(gm.user_id, d.day, tz)
      ) m join public.profiles pr on pr.id = m.user_id;
    picked := picked[1:p_per_day];
    foreach u in array coalesce(picked, '{}') loop
      picked_now := jsonb_set(picked_now, array[u::text], to_jsonb(coalesce((picked_now ->> u::text)::int, 0) + 1));
    end loop;
    result := result || jsonb_build_array(jsonb_build_object('date', d.day, 'users', to_jsonb(coalesce(picked, '{}'))));
  end loop;
  return result;
end;
$$;
revoke all on function public.suggest_task_days(uuid, date, date, integer, uuid[]) from public, anon;
grant execute on function public.suggest_task_days(uuid, date, date, integer, uuid[]) to authenticated;
