-- Owner request: when a task or a duty schedule is shared in the group, the chat shows it as a
-- table with a good design (title, period, a header row and one row per day), not as plain text.
-- A "card" message carries the table as a small JSON document; the chat draws it.

alter table public.messages drop constraint messages_kind_check;
alter table public.messages add constraint messages_kind_check
  check (kind in ('TEXT', 'IMAGE', 'SYSTEM', 'CARD'));

-- Posts a table in the chat of a group. Long tables are split over several cards so each fits.
create function private.post_table(
  p_group uuid, p_title text, p_subtitle text, p_columns jsonb, p_rows jsonb, p_footer text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  conv uuid := private.ensure_group_conversation(p_group);
  pages jsonb[] := '{}';
  running jsonb := '[]'::jsonb;
  candidate jsonb;
  r jsonb;
  n integer;
  i integer;
  doc jsonb;
begin
  for r in select * from jsonb_array_elements(p_rows) loop
    candidate := running || jsonb_build_array(r);
    if jsonb_array_length(running) > 0 and length(jsonb_build_object('rows', candidate)::text) > 3000 then
      pages := pages || running;
      running := jsonb_build_array(r);
    else
      running := candidate;
    end if;
  end loop;
  if jsonb_array_length(running) > 0 then
    pages := pages || running;
  end if;
  n := coalesce(array_length(pages, 1), 0);
  for i in 1 .. n loop
    doc := jsonb_build_object(
      'v', 1,
      'title', left(p_title, 80) || case when n > 1 then ' (' || i || '/' || n || ')' else '' end,
      'subtitle', left(coalesce(p_subtitle, ''), 160),
      'columns', p_columns,
      'rows', pages[i],
      'footer', left(coalesce(p_footer, ''), 120));
    -- A real clock for each page, so the pages stay in order.
    insert into public.messages (conversation_id, sender_id, kind, body, created_at)
    values (conv, null, 'CARD', doc::text, clock_timestamp());
    update public.conversations set last_message_at = clock_timestamp() where id = conv;
  end loop;
end;
$$;
revoke all on function private.post_table(uuid, text, text, jsonb, jsonb, text) from public, anon, authenticated;

-- A shared duty schedule as a table: one row for each day, post and shift with the people on it.
-- For a schedule made together with other groups, each name carries the group it comes from.
create function private.post_schedule_card(p_schedule uuid, p_group uuid, p_by uuid, p_with_groups boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  tz text;
  rws jsonb;
  duties text;
  first_day date;
  last_day date;
begin
  select * into sch from public.schedules where id = p_schedule;
  select timezone into tz from public.groups where id = p_group;
  select string_agg(distinct sl.duty_name, ', '), min(sl.slot_date), max(sl.slot_date)
    into duties, first_day, last_day
    from public.schedule_slots sl where sl.schedule_id = p_schedule;
  select coalesce(jsonb_agg(jsonb_build_array(day_text, post_name, shift_text, people_text) order by slot_date, starts, post_name), '[]'::jsonb)
    into rws
    from (
      select sl.slot_date,
             min(sl.starts_at) as starts,
             to_char(sl.slot_date, 'Dy DD Mon') as day_text,
             sl.post_name,
             sl.shift_name || ' ' || to_char(min(sl.starts_at) at time zone tz, 'HH24:MI') || '-'
               || to_char(min(sl.ends_at) at time zone tz, 'HH24:MI') as shift_text,
             coalesce(
               nullif(string_agg(
                 case when a.id is null then null
                      when p_with_groups and gg.name is not null then pr.display_name || ' (' || gg.name || ')'
                      else pr.display_name end,
                 ', ' order by pr.display_name), ''),
               '—')
             || case when count(*) filter (where a.id is null) > 0
                     then ' + ' || count(*) filter (where a.id is null) || ' open' else '' end as people_text
        from public.schedule_slots sl
        left join public.assignments a on a.slot_id = sl.id
        left join public.profiles pr on pr.id = a.user_id
        left join public.groups gg on gg.id = a.member_group_id
       where sl.schedule_id = p_schedule
       group by sl.slot_date, sl.post_name, sl.shift_name, sl.duty_name
    ) q;
  perform private.post_table(
    p_group, sch.name,
    coalesce(duties, '') || ' · ' || to_char(first_day, 'DD Mon') || ' – ' || to_char(last_day, 'DD Mon'),
    '["Date","Post","Shift","People"]'::jsonb, rws,
    'Shared by ' || coalesce((select display_name from public.profiles where id = p_by), ''));
end;
$$;
revoke all on function private.post_schedule_card(uuid, uuid, uuid, boolean) from public, anon, authenticated;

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

  perform private.post_schedule_card(p_schedule, sch.group_id, me, false);
  perform private.write_audit(sch.group_id, me, 'schedule.shared', 'schedule', p_schedule,
    jsonb_build_object('status', 'DRAFT'), jsonb_build_object('status', 'SHARED', 'people', people));
  return jsonb_build_object('shared', true, 'people_notified', people);
end;
$$;

create or replace function public.share_joint(p_schedule uuid, p_group uuid)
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
  perform private.post_schedule_card(p_schedule, p_group, me, true);
  perform private.write_audit(p_group, me, 'joint.shared', 'schedule', p_schedule, null,
    jsonb_build_object('people', people));
  return jsonb_build_object('shared', true, 'people_notified', people);
end;
$$;

create or replace function public.share_task_days(p_task uuid, p_from date, p_to date, p_group boolean, p_people boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.tasks;
  me uuid;
  rws jsonb;
  first_day date;
  last_day date;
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
    select coalesce(jsonb_agg(jsonb_build_array(to_char(dd, 'Dy DD Mon'), names) order by dd), '[]'::jsonb),
           min(dd), max(dd)
      into rws, first_day, last_day
      from (
        select o.occ_date as dd,
               string_agg(pr.display_name, ', ' order by pr.display_name) as names
          from public.task_occurrences o
          join public.profiles pr on pr.id = o.assignee_id
         where o.task_id = p_task and o.occ_date between p_from and p_to
         group by o.occ_date
      ) q;
    if jsonb_array_length(rws) > 0 then
      perform private.post_table(
        t.group_id, t.title,
        'Task · ' || to_char(first_day, 'DD Mon') || ' – ' || to_char(last_day, 'DD Mon'),
        '["Date","People"]'::jsonb, rws,
        'Shared by ' || coalesce((select display_name from public.profiles where id = me), ''));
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
