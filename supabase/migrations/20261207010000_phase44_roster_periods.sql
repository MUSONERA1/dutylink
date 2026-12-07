-- Owner request (2026-12-07): "make sure duties work well with their posts to make a good duty roster". A
-- schedule (duty roster) can now cover one day, one week, two weeks or a month (from the start day to the
-- day before the same date of the next month). The number of places stays limited to 5000.

alter table public.schedules drop constraint schedules_period_type_check;
alter table public.schedules add constraint schedules_period_type_check
  check (period_type in ('DAILY', 'WEEKLY', 'TWO_WEEKS', 'MONTHLY'));

create or replace function public.create_schedule(
  p_group uuid, p_name text, p_duty_ids uuid[], p_period text, p_start date
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_permission(p_group, 'SCHEDULE');
  sid uuid;
  last_day date;
  made integer;
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 80 then
    raise exception 'schedule name must be 1 to 80 characters' using errcode = '22023';
  end if;
  if p_period not in ('DAILY', 'WEEKLY', 'TWO_WEEKS', 'MONTHLY') then
    raise exception 'period must be DAILY, WEEKLY, TWO_WEEKS or MONTHLY' using errcode = '22023';
  end if;
  if p_start is null then
    raise exception 'choose a start date' using errcode = '22023';
  end if;
  if p_duty_ids is null or cardinality(p_duty_ids) = 0 then
    raise exception 'choose at least one duty' using errcode = '22023';
  end if;
  if exists (
    select 1 from unnest(p_duty_ids) d
     where not exists (select 1 from public.duties x where x.id = d and x.group_id = p_group)
  ) then
    raise exception 'unknown duty' using errcode = '22023';
  end if;
  last_day := case p_period
    when 'DAILY' then p_start
    when 'WEEKLY' then p_start + 6
    when 'TWO_WEEKS' then p_start + 13
    else (p_start + interval '1 month')::date - 1
  end;

  insert into public.schedules (group_id, name, duty_ids, period_type, start_date, end_date, created_by)
  values (p_group, btrim(p_name), p_duty_ids, p_period, p_start, last_day, me)
  returning id into sid;

  insert into public.schedule_slots (
    schedule_id, group_id, duty_id, post_id, shift_id, duty_name, duty_color, post_name, shift_name,
    slot_date, unit, starts_at, ends_at)
  select sid, p_group, a.duty_id, a.post_id, a.shift_id, a.duty_name, a.duty_color, a.post_name, a.shift_name,
         a.slot_date, u, a.starts_at, a.ends_at
    from private.active_slots(p_group, p_duty_ids, p_start, last_day) a
    cross join lateral generate_series(1, a.manpower) as u;
  get diagnostics made = row_count;
  if made > 5000 then
    raise exception 'this schedule would have % slots; choose fewer duties or days', made using errcode = '22023';
  end if;

  perform private.write_audit(p_group, me, 'schedule.created', 'schedule', sid, null,
    jsonb_build_object('name', btrim(p_name), 'period', p_period, 'start', p_start, 'slots', made));
  return sid;
end;
$$;

-- Auto-fill: turns on each shift as well as each post.
-- The rotation counted turns per post only, so in a month one person could collect three times the nights
-- of another. Each shift now has its turns too: a soft weight after the post's cycle, beside the week's and
-- month's workload, consecutive days and rest since the last duty (guide 7.2).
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
  slvl integer;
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
                       pg_temp.af_elig, pg_temp.af_rot, pg_temp.af_srot, pg_temp.af_out, pg_temp.af_task;

  create temp table af_members on commit drop as
    select m.user_id, m.qualification_tags as tags
      from public.group_members m
     where m.group_id = sch.group_id and m.status = 'ACTIVE' and m.schedulable;
  create unique index on pg_temp.af_members (user_id);

  -- Slots to fill: empty ones, and (when asked) those an earlier auto-fill filled. Never locked ones.
  create temp table af_slots on commit drop as
    select sl.id, coalesce(sl.post_id, zero) as pid, coalesce(sl.shift_id, zero) as sid,
           sl.slot_date, sl.starts_at, sl.ends_at,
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

  -- Turns on each shift too (nights, mornings...), so nobody collects the nights of a post.
  create temp table af_srot on commit drop as
    select coalesce(o.shift_id, zero) as sid, a.user_id, count(*)::integer as n
      from public.assignments a
      join public.schedule_slots o on o.id = a.slot_id
      join public.schedules sc on sc.id = o.schedule_id
     where a.user_id in (select user_id from pg_temp.af_members)
       and coalesce(o.shift_id, zero) in (select sid from pg_temp.af_slots)
       and (sc.status = 'SHARED' or sc.id = p_schedule)
       and a.slot_id not in (select id from pg_temp.af_slots)
     group by 1, 2;
  create unique index on pg_temp.af_srot (sid, user_id);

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
    -- The fewest turns on this shift among the people of the post.
    select coalesce(min(coalesce(r.n, 0)), 0) into slvl
      from pg_temp.af_elig e left join pg_temp.af_srot r on r.sid = cur.sid and r.user_id = e.user_id
     where e.pid = cur_pid;

    select c.user_id into pick
      from (
        select e.user_id,
               coalesce(r.n, 0) as served,
               coalesce(sr.n, 0) as shift_served,
               coalesce(b.wk, 0) as wk, coalesce(b.mo, 0) as mo, coalesce(b.dy, 0) as dy,
               coalesce(b.consec, false) as consec, b.last_end,
               exists (select 1 from pg_temp.af_task k where k.user_id = e.user_id and k.starts_at < cur.ends_at and k.ends_at > cur.starts_at) as has_task
          from pg_temp.af_elig e
          left join pg_temp.af_rot r on r.pid = e.pid and r.user_id = e.user_id
          left join pg_temp.af_srot sr on sr.sid = cur.sid and sr.user_id = e.user_id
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
              + (c.shift_served - slvl) * 8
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
      insert into pg_temp.af_srot (sid, user_id, n) values (cur.sid, pick, 1)
        on conflict (sid, user_id) do update set n = pg_temp.af_srot.n + 1;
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
