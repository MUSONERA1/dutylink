-- Phase 10: sharing, My Duties and notifications.
--
-- Sharing publishes a draft: every member of the group can then read it, every assigned person is
-- notified, and it counts for rotation and conflict checks. My Duties lists a person's duties across
-- all their groups with the people they work with. Reminders (evening before and one hour before) are
-- created by a job that runs every few minutes; the notification rows are what the push sender
-- (Phase 15) delivers.
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- Reminder settings (per person) and what was already sent
-- ---------------------------------------------------------------------------
create table public.reminder_settings (
  user_id             uuid primary key references public.profiles (id) on delete cascade,
  evening_enabled     boolean not null default true,
  evening_hour        integer not null default 20 check (evening_hour between 0 and 23),
  hour_before_enabled boolean not null default true,
  updated_at          timestamptz not null default now()
);
alter table public.reminder_settings enable row level security;
create policy "reminder settings: own" on public.reminder_settings for select to authenticated
  using (user_id = (select auth.uid()));
revoke all on public.reminder_settings from anon, authenticated;
grant select on public.reminder_settings to authenticated;

create table public.duty_reminders (
  assignment_id uuid not null references public.assignments (id) on delete cascade,
  kind          text not null check (kind in ('EVENING', 'HOUR')),
  sent_at       timestamptz not null default now(),
  primary key (assignment_id, kind)
);
alter table public.duty_reminders enable row level security;
revoke all on public.duty_reminders from anon, authenticated;

create function public.get_reminder_settings()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  r public.reminder_settings;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  select * into r from public.reminder_settings where user_id = me;
  return jsonb_build_object(
    'evening_enabled', coalesce(r.evening_enabled, true),
    'evening_hour', coalesce(r.evening_hour, 20),
    'hour_before_enabled', coalesce(r.hour_before_enabled, true));
end;
$$;

create function public.set_reminder_settings(
  p_evening_enabled boolean, p_evening_hour integer, p_hour_before_enabled boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if p_evening_hour is null or p_evening_hour not between 0 and 23 then
    raise exception 'the evening reminder hour must be 0 to 23' using errcode = '22023';
  end if;
  insert into public.reminder_settings (user_id, evening_enabled, evening_hour, hour_before_enabled)
  values (me, coalesce(p_evening_enabled, true), p_evening_hour, coalesce(p_hour_before_enabled, true))
  on conflict (user_id) do update
    set evening_enabled = excluded.evening_enabled, evening_hour = excluded.evening_hour,
        hour_before_enabled = excluded.hour_before_enabled, updated_at = now();
end;
$$;

-- ---------------------------------------------------------------------------
-- Checks before sharing (FR-36) and sharing itself (FR-35)
-- ---------------------------------------------------------------------------
create function public.pre_share_check(p_schedule uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  perform private.require_permission(sch.group_id, 'SCHEDULE');
  return jsonb_build_object(
    'status', sch.status,
    'total', (select count(*) from public.schedule_slots where schedule_id = p_schedule),
    'filled', (select count(*) from public.assignments where schedule_id = p_schedule),
    'unfilled', (select count(*) from public.schedule_slots sl
                  where sl.schedule_id = p_schedule
                    and not exists (select 1 from public.assignments a where a.slot_id = sl.id)),
    'needs_replacement', (select count(*) from public.schedule_slots where schedule_id = p_schedule and needs_replacement),
    'with_warnings', (select count(*) from public.assignments where schedule_id = p_schedule and jsonb_array_length(warnings) > 0),
    'over_assigned', (select count(distinct a.user_id) from public.assignments a
                       where a.schedule_id = p_schedule and a.warnings @> '[{"code":"OVERLAP"}]'),
    'warnings', coalesce((
      select jsonb_agg(jsonb_build_object(
        'slot', a.slot_id, 'user', a.user_id, 'name', p.display_name, 'post', sl.post_name,
        'shift', sl.shift_name, 'date', sl.slot_date,
        'codes', (select jsonb_agg(w ->> 'code') from jsonb_array_elements(a.warnings) w))
        order by sl.slot_date, sl.starts_at)
      from public.assignments a
      join public.schedule_slots sl on sl.id = a.slot_id
      join public.profiles p on p.id = a.user_id
      where a.schedule_id = p_schedule and jsonb_array_length(a.warnings) > 0), '[]'::jsonb));
end;
$$;

create function public.share_schedule(p_schedule uuid)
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

-- ---------------------------------------------------------------------------
-- My Duties: my assignments in shared schedules of every group, with co-workers
-- ---------------------------------------------------------------------------
create function public.my_duties(p_from date, p_to date)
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
       and sl.slot_date between p_from and p_to
     order by sl.starts_at, sl.post_name;
end;
$$;

-- ---------------------------------------------------------------------------
-- Reminders: the evening before (default 20:00 group time) and one hour before
-- ---------------------------------------------------------------------------
create function private.send_duty_reminders(p_now timestamptz default now())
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
     where sl.starts_at > p_now and sl.starts_at < p_now + interval '2 days'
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
revoke all on function private.send_duty_reminders(timestamptz) from public, anon, authenticated;

-- Every 5 minutes with pg_cron where the extension exists (Supabase); skipped elsewhere (tests).
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('duty-reminders', '*/5 * * * *', 'select private.send_duty_reminders()');
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
revoke all on function
  public.get_reminder_settings(),
  public.set_reminder_settings(boolean, integer, boolean),
  public.pre_share_check(uuid),
  public.share_schedule(uuid),
  public.my_duties(date, date)
  from public, anon;
grant execute on function
  public.get_reminder_settings(),
  public.set_reminder_settings(boolean, integer, boolean),
  public.pre_share_check(uuid),
  public.share_schedule(uuid),
  public.my_duties(date, date)
  to authenticated;
