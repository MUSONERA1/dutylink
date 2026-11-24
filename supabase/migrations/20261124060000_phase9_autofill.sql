-- Phase 9: automatic fair-rotation scheduling (guide section 7).
--
-- The engine is a SQL function (auto_fill_schedule) rather than an Edge Function: it deploys with the
-- migrations, runs next to the data and is tested with the same PGlite harness. It fills only slots that
-- are empty (and, when asked, slots filled earlier by auto-fill), never touches locked slots or manual
-- assignments, and hands the result to apply_assignments as ONE batch, so a single undo reverts it.
-- ===========================================================================

-- Batches may now be larger (auto-fill of a big schedule).
create or replace function public.apply_assignments(p_schedule uuid, p_ops jsonb, p_override_reason text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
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
  me := private.require_permission(sch.group_id, 'SCHEDULE');
  if sch.status <> 'DRAFT' then
    raise exception 'only drafts can be edited' using errcode = '22023';
  end if;
  if p_ops is null or jsonb_typeof(p_ops) <> 'array' or jsonb_array_length(p_ops) > 6000 then
    raise exception 'send a list of at most 6000 operations' using errcode = '22023';
  end if;
  perform private.take_lock(p_schedule, me);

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
          select jsonb_build_object('user', a.user_id, 'locked', sl.locked, 'source', a.source)
            into v
            from public.schedule_slots sl left join public.assignments a on a.slot_id = sl.id
           where sl.id = sid and sl.schedule_id = p_schedule;
          if v is null then
            raise exception 'slot does not belong to this schedule' using errcode = '22023';
          end if;
          orig := orig || jsonb_build_object(sid::text, v);
          tgt := tgt || jsonb_build_object(sid::text, v);
        end if;
      end loop;

      if kind = 'assign' then
        if nullif(op ->> 'user', '') is null then
          raise exception 'assign needs a user' using errcode = '22023';
        end if;
        sid := ids[1];
        tgt := jsonb_set(tgt, array[sid::text], (tgt -> sid::text)
          || jsonb_build_object('user', op ->> 'user', 'source', coalesce(op ->> 'source', 'MANUAL')));
      elsif kind = 'remove' then
        sid := ids[1];
        tgt := jsonb_set(tgt, array[sid::text], (tgt -> sid::text) || jsonb_build_object('user', null, 'source', null));
      elsif kind = 'lock' or kind = 'unlock' then
        sid := ids[1];
        tgt := jsonb_set(tgt, array[sid::text], (tgt -> sid::text) || jsonb_build_object('locked', kind = 'lock'));
      elsif kind = 'swap' then
        a_state := tgt -> ids[1]::text;
        b_state := tgt -> ids[2]::text;
        tgt := jsonb_set(tgt, array[ids[1]::text], a_state || jsonb_build_object('user', b_state -> 'user', 'source', b_state -> 'source'));
        tgt := jsonb_set(tgt, array[ids[2]::text], b_state || jsonb_build_object('user', a_state -> 'user', 'source', a_state -> 'source'));
      else -- set: exact state, used by undo and redo
        sid := ids[1];
        tgt := jsonb_set(tgt, array[sid::text], jsonb_build_object(
          'user', nullif(op ->> 'user', ''),
          'locked', coalesce((op ->> 'locked')::boolean, false),
          'source', case when nullif(op ->> 'user', '') is null then null else coalesce(op ->> 'source', 'MANUAL') end));
      end if;
    end loop;

    -- 2. Free the slots that lose their person, and apply lock changes.
    for k, v in select * from jsonb_each(tgt) loop
      o := orig -> k;
      if o = v then
        continue;
      end if;
      cnt := cnt + 1;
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
      if not exists (
        select 1 from public.group_members m
         where m.group_id = sch.group_id and m.user_id = (v ->> 'user')::uuid and m.status = 'ACTIVE'
      ) then
        raise exception 'that person is not an active member of this group' using errcode = 'P0001';
      end if;
      found_problems := private.assignment_problems(k::uuid, (v ->> 'user')::uuid);
      insert into public.assignments (slot_id, schedule_id, user_id, member_group_id, source, warnings, override_reason, assigned_by)
      values (k::uuid, p_schedule, (v ->> 'user')::uuid, sch.group_id, coalesce(v ->> 'source', 'MANUAL'),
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

  if cnt > 0 then
    update public.schedules set revision = revision + 1 where id = p_schedule;
    perform private.write_audit(sch.group_id, me, 'schedule.edited', 'schedule', p_schedule, null,
      jsonb_build_object('changed_slots', cnt,
        'overrides', jsonb_array_length(problems), 'override_reason', reason));
  end if;
  return jsonb_build_object('applied', true, 'changed', cnt, 'problems', problems,
    'inverse', clear_inv || assign_inv);
end;
$$;


-- ===========================================================================
-- The engine
-- ===========================================================================
-- Hard rules (never broken): active member, not unavailable, eligible for the post, no overlapping
-- slot in any group (this draft + every shared schedule), minimum rest, max shifts per day and per
-- week, locked and manual assignments kept.
-- Preference (lowest score wins):
--   rotation tier (has not served this post in the current cycle) * 1000
--   + duties this week * 50 + duties this month * 10
--   + a duty the day before or after * 30
--   - hours since the last duty * 0.1 (at most 240 hours counted)
-- Ties are broken by a seeded hash of the slot's place (post, day, time, unit) and the person, so the same
-- seed gives the same result every time, even for a rebuilt schedule.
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
  perform private.take_lock(p_schedule, me);
  select * into g from public.groups where id = sch.group_id;
  rest := make_interval(hours => coalesce((g.settings ->> 'restHours')::integer, 0));
  maxd := coalesce((g.settings ->> 'maxShiftsPerDay')::integer, 1);
  maxw := coalesce((g.settings ->> 'maxShiftsPerWeek')::integer, 7);

  drop table if exists pg_temp.af_members, pg_temp.af_slots, pg_temp.af_busy, pg_temp.af_off,
                       pg_temp.af_elig, pg_temp.af_rot, pg_temp.af_out;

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
               coalesce(b.consec, false) as consec, b.last_end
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

revoke all on function public.auto_fill_schedule(uuid, jsonb), public.apply_assignments(uuid, jsonb, text) from public, anon;
grant execute on function public.auto_fill_schedule(uuid, jsonb), public.apply_assignments(uuid, jsonb, text) to authenticated;
