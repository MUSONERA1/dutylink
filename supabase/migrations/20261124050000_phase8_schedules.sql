-- Phase 8: schedule board and manual scheduling.
--
-- A schedule is built from the saved duties (templates of Phase 6): one slot per person needed
-- on every post/shift/day. Every edit is a batch (assign, remove, swap, lock, unlock) applied
-- atomically on the server; the server returns the inverse batch so the app can undo and redo.
-- Conflicts (busy elsewhere, sick, rest rules, not eligible) are decided here, never in the app.
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- Unavailability (sick, break, leave). Phase 7 fills this from approved requests;
-- scheduling only reads it.
-- ---------------------------------------------------------------------------
create table public.member_unavailability (
  id         uuid primary key default gen_random_uuid(),
  group_id   uuid not null references public.groups (id) on delete cascade,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  kind       text not null check (kind in ('SICK', 'BREAK', 'LEAVE')),
  starts_at  timestamptz not null,
  ends_at    timestamptz not null,
  reason     text check (reason is null or char_length(reason) <= 500),
  created_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  check (ends_at > starts_at)
);
create index member_unavailability_user on public.member_unavailability (user_id, starts_at, ends_at);

-- ---------------------------------------------------------------------------
-- Schedules, slots, assignments
-- ---------------------------------------------------------------------------
create table public.schedules (
  id          uuid primary key default gen_random_uuid(),
  group_id    uuid not null references public.groups (id) on delete cascade,
  name        text not null check (char_length(btrim(name)) between 1 and 80),
  kind        text not null default 'GROUP' check (kind in ('GROUP', 'JOINT')),
  duty_ids    uuid[] not null,
  period_type text not null check (period_type in ('DAILY', 'WEEKLY')),
  start_date  date not null,
  end_date    date not null,
  status      text not null default 'DRAFT' check (status in ('DRAFT', 'SHARED', 'ARCHIVED')),
  revision    integer not null default 0,
  seed        integer not null default floor(random() * 1000000000)::integer,
  locked_by   uuid references public.profiles (id),
  locked_at   timestamptz,
  created_by  uuid references public.profiles (id),
  shared_at   timestamptz,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  check (end_date >= start_date)
);
create index schedules_group on public.schedules (group_id, status, start_date desc);

create table public.schedule_slots (
  id                uuid primary key default gen_random_uuid(),
  schedule_id       uuid not null references public.schedules (id) on delete cascade,
  group_id          uuid not null references public.groups (id) on delete cascade,
  -- The template ids may disappear later; the names are kept so shared schedules stay readable.
  duty_id           uuid references public.duties (id) on delete set null,
  post_id           uuid references public.posts (id) on delete set null,
  shift_id          uuid references public.shifts (id) on delete set null,
  duty_name         text not null,
  duty_color        text not null,
  post_name         text not null,
  shift_name        text not null,
  slot_date         date not null,
  unit              integer not null check (unit >= 1),
  starts_at         timestamptz not null,
  ends_at           timestamptz not null,
  locked            boolean not null default false,
  needs_replacement boolean not null default false,
  unique (schedule_id, shift_id, slot_date, unit)
);
create index schedule_slots_schedule on public.schedule_slots (schedule_id, slot_date);
create index schedule_slots_time on public.schedule_slots (starts_at, ends_at);

create table public.assignments (
  id              uuid primary key default gen_random_uuid(),
  slot_id         uuid not null unique references public.schedule_slots (id) on delete cascade,
  schedule_id     uuid not null references public.schedules (id) on delete cascade,
  user_id         uuid not null references public.profiles (id),
  -- The group the person belongs to (differs from the schedule's group in joint schedules).
  member_group_id uuid not null references public.groups (id) on delete cascade,
  source          text not null default 'MANUAL' check (source in ('MANUAL', 'AUTO')),
  warnings        jsonb not null default '[]'::jsonb,
  override_reason text check (override_reason is null or char_length(override_reason) <= 500),
  assigned_by     uuid references public.profiles (id),
  created_at      timestamptz not null default now()
);
create index assignments_user on public.assignments (user_id);
create index assignments_schedule on public.assignments (schedule_id);

create trigger schedules_set_updated_at before update on public.schedules
  for each row execute function public.set_updated_at();

alter table public.member_unavailability enable row level security;
alter table public.schedules enable row level security;
alter table public.schedule_slots enable row level security;
alter table public.assignments enable row level security;

-- People see their own unavailability; those who schedule or handle requests see the group's.
create policy "unavailability: own or leaders" on public.member_unavailability for select to authenticated
  using (
    user_id = (select auth.uid())
    or private.me_has_permission(group_id, 'SCHEDULE')
    or private.me_has_permission(group_id, 'HANDLE_REQUESTS')
  );

-- Drafts are only for schedulers; shared and archived schedules are for every member (V-1).
create policy "schedules: members read shared, schedulers read drafts" on public.schedules
  for select to authenticated
  using (
    private.me_in_group(group_id)
    and (status <> 'DRAFT' or private.me_has_permission(group_id, 'SCHEDULE'))
  );
create policy "slots: follow the schedule" on public.schedule_slots for select to authenticated
  using (exists (select 1 from public.schedules s where s.id = schedule_id));
create policy "assignments: follow the schedule" on public.assignments for select to authenticated
  using (exists (select 1 from public.schedules s where s.id = schedule_id));

revoke all on public.member_unavailability, public.schedules, public.schedule_slots, public.assignments
  from anon, authenticated;
grant select on public.member_unavailability, public.schedules, public.schedule_slots, public.assignments
  to authenticated;

-- ===========================================================================
-- Draft lock: one scheduler edits a draft at a time (expires after 15 minutes)
-- ===========================================================================
create function private.take_lock(p_schedule uuid, p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  holder text;
begin
  update public.schedules
     set locked_by = p_user, locked_at = now()
   where id = p_schedule
     and (locked_by is null or locked_by = p_user or locked_at < now() - interval '15 minutes');
  if not found then
    select p.display_name into holder
      from public.schedules s join public.profiles p on p.id = s.locked_by
     where s.id = p_schedule;
    raise exception 'being edited by %', coalesce(holder, 'another scheduler') using errcode = 'P0001';
  end if;
end;
$$;

create function public.acquire_schedule_lock(p_schedule uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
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
end;
$$;

create function public.release_schedule_lock(p_schedule uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'SCHEDULE');
  -- Only the holder lets go, or the group admin takes a stuck lock over.
  if sch.locked_by = me or exists (select 1 from public.groups g where g.id = sch.group_id and g.admin_user_id = me) then
    update public.schedules set locked_by = null, locked_at = null where id = p_schedule;
  end if;
end;
$$;

-- ===========================================================================
-- Conflicts: everything that makes an assignment questionable. Used by the picker
-- (candidate states) and by the batch (warnings that need a reason).
-- ===========================================================================
create function private.assignment_problems(p_slot uuid, p_user uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  sl public.schedule_slots;
  sch public.schedules;
  g public.groups;
  po public.posts;
  gm public.group_members;
  out jsonb := '[]'::jsonb;
  r record;
  rest numeric;
  maxd integer;
  maxw integer;
  day_count integer := 0;
  week_count integer := 0;
  overlap_done boolean := false;
  rest_done boolean := false;
  restr jsonb;
  eligible boolean := true;
  own boolean;
begin
  select * into sl from public.schedule_slots where id = p_slot;
  select * into sch from public.schedules where id = sl.schedule_id;
  select * into g from public.groups where id = sch.group_id;
  select * into gm from public.group_members where group_id = sch.group_id and user_id = p_user and status = 'ACTIVE';
  rest := coalesce((g.settings ->> 'restHours')::numeric, 0);
  maxd := coalesce((g.settings ->> 'maxShiftsPerDay')::integer, 1);
  maxw := coalesce((g.settings ->> 'maxShiftsPerWeek')::integer, 7);

  -- Sick, on break or on leave
  select u.kind, u.starts_at, u.ends_at into r
    from public.member_unavailability u
   where u.user_id = p_user and u.starts_at < sl.ends_at and u.ends_at > sl.starts_at
   order by u.starts_at limit 1;
  if r.kind is not null then
    out := out || jsonb_build_array(jsonb_build_object(
      'code', 'UNAVAILABLE', 'kind', r.kind, 'starts_at', r.starts_at, 'ends_at', r.ends_at));
  end if;

  -- Eligible for the post (selected members or qualification tags)
  if sl.post_id is not null then
    select * into po from public.posts where id = sl.post_id;
    restr := po.restriction;
    if coalesce(jsonb_array_length(restr -> 'memberIds'), 0) > 0
       or coalesce(jsonb_array_length(restr -> 'tags'), 0) > 0 then
      eligible := (restr -> 'memberIds') ? p_user::text
        or coalesce(gm.qualification_tags, '{}') && array(select jsonb_array_elements_text(restr -> 'tags'));
    end if;
    if not eligible then
      out := out || jsonb_build_array(jsonb_build_object('code', 'NOT_ELIGIBLE'));
    end if;
  end if;

  -- The person's other assignments: in this schedule (draft) and in every shared schedule
  for r in
    select o.id as slot_id, o.starts_at, o.ends_at, o.slot_date, o.duty_name, o.post_name, o.shift_name,
           sc.group_id, gg.name as group_name, (sc.group_id = sch.group_id) as same_group
      from public.assignments a
      join public.schedule_slots o on o.id = a.slot_id
      join public.schedules sc on sc.id = o.schedule_id
      join public.groups gg on gg.id = sc.group_id
     where a.user_id = p_user and a.slot_id <> p_slot
       and (sc.id = sch.id or sc.status = 'SHARED')
     order by o.starts_at
  loop
    own := r.same_group;
    if r.starts_at < sl.ends_at and r.ends_at > sl.starts_at then
      if not overlap_done then
        overlap_done := true;
        out := out || jsonb_build_array(jsonb_build_object(
          'code', 'OVERLAP', 'group_name', r.group_name, 'starts_at', r.starts_at, 'ends_at', r.ends_at,
          'post_name', case when own then r.post_name end, 'shift_name', case when own then r.shift_name end));
      end if;
    elsif rest > 0 and not rest_done
          and r.ends_at > sl.starts_at - make_interval(hours => rest::integer)
          and r.starts_at < sl.ends_at + make_interval(hours => rest::integer) then
      rest_done := true;
      out := out || jsonb_build_array(jsonb_build_object(
        'code', 'REST', 'hours', rest, 'group_name', r.group_name, 'starts_at', r.starts_at, 'ends_at', r.ends_at));
    end if;
    if r.slot_date = sl.slot_date then
      day_count := day_count + 1;
    end if;
    if date_trunc('week', r.slot_date::timestamp) = date_trunc('week', sl.slot_date::timestamp) then
      week_count := week_count + 1;
    end if;
  end loop;

  if day_count + 1 > maxd then
    out := out || jsonb_build_array(jsonb_build_object('code', 'MAX_PER_DAY', 'count', day_count + 1, 'max', maxd));
  end if;
  if week_count + 1 > maxw then
    out := out || jsonb_build_array(jsonb_build_object('code', 'MAX_PER_WEEK', 'count', week_count + 1, 'max', maxw));
  end if;
  return out;
end;
$$;

-- ===========================================================================
-- Creating and listing schedules
-- ===========================================================================
create function public.create_schedule(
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
  if p_period not in ('DAILY', 'WEEKLY') then
    raise exception 'period must be DAILY or WEEKLY' using errcode = '22023';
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
  last_day := case p_period when 'DAILY' then p_start else p_start + 6 end;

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

create function public.list_schedules(p_group uuid)
returns table (
  id uuid, name text, status text, period_type text, start_date date, end_date date,
  duty_names text[], slot_count integer, filled_count integer,
  locked_by_name text, updated_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_member(p_group);
  can_draft boolean := private.has_permission(p_group, me, 'SCHEDULE');
begin
  return query
    select s.id, s.name, s.status, s.period_type, s.start_date, s.end_date,
           array(select d.name from public.duties d where d.id = any (s.duty_ids) order by d.name),
           (select count(*)::integer from public.schedule_slots x where x.schedule_id = s.id),
           (select count(*)::integer from public.assignments a where a.schedule_id = s.id),
           case when s.locked_at > now() - interval '15 minutes' then (select p.display_name from public.profiles p where p.id = s.locked_by) end,
           s.updated_at
      from public.schedules s
     where s.group_id = p_group and (s.status <> 'DRAFT' or can_draft)
     order by s.start_date desc, s.created_at desc;
end;
$$;

-- The whole board: schedule details plus every slot with who is in it.
create function public.get_schedule(p_schedule uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  sch public.schedules;
  g public.groups;
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found or me is null or not private.is_member(sch.group_id, me)
     or (sch.status = 'DRAFT' and not private.has_permission(sch.group_id, me, 'SCHEDULE')) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select * into g from public.groups where id = sch.group_id;
  return jsonb_build_object(
    'id', sch.id, 'group_id', sch.group_id, 'name', sch.name, 'kind', sch.kind, 'status', sch.status,
    'period_type', sch.period_type, 'start_date', sch.start_date, 'end_date', sch.end_date,
    'revision', sch.revision, 'timezone', g.timezone,
    'locked_by', sch.locked_by,
    'locked_by_name', case when sch.locked_at > now() - interval '15 minutes'
      then (select p.display_name from public.profiles p where p.id = sch.locked_by) end,
    'locked_by_me', sch.locked_by = me and sch.locked_at > now() - interval '15 minutes',
    'slots', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', sl.id, 'duty_id', sl.duty_id, 'duty_name', sl.duty_name, 'duty_color', sl.duty_color,
        'post_id', sl.post_id, 'post_name', sl.post_name, 'shift_id', sl.shift_id, 'shift_name', sl.shift_name,
        'date', sl.slot_date, 'unit', sl.unit, 'starts_at', sl.starts_at, 'ends_at', sl.ends_at,
        'locked', sl.locked, 'needs_replacement', sl.needs_replacement,
        'user_id', a.user_id, 'user_name', p.display_name, 'rank_title', gm.rank_title,
        'source', a.source, 'warnings', coalesce(a.warnings, '[]'::jsonb)
      ) order by sl.slot_date, sl.starts_at, sl.duty_name, sl.post_name, sl.shift_name, sl.unit)
      from public.schedule_slots sl
      left join public.assignments a on a.slot_id = sl.id
      left join public.profiles p on p.id = a.user_id
      left join public.group_members gm on gm.group_id = a.member_group_id and gm.user_id = a.user_id
      where sl.schedule_id = sch.id), '[]'::jsonb)
  );
end;
$$;

-- Everyone who could fill a slot, with their state (the member picker).
create function public.get_slot_candidates(p_slot uuid)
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
begin
  select * into sl from public.schedule_slots where id = p_slot;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select * into sch from public.schedules where id = sl.schedule_id;
  perform private.require_permission(sch.group_id, 'SCHEDULE');
  return query
    with c as (
      select m.user_id, p.display_name, m.rank_title, m.qualification_tags,
             private.assignment_problems(p_slot, m.user_id) as problems,
             exists (select 1 from public.assignments a where a.slot_id = p_slot and a.user_id = m.user_id) as here
        from public.group_members m
        join public.profiles p on p.id = m.user_id
       where m.group_id = sch.group_id and m.status = 'ACTIVE'
    )
    select c.user_id, c.display_name, c.rank_title, c.qualification_tags,
           case
             when c.here then 'ASSIGNED_HERE'
             when c.problems @> '[{"code":"UNAVAILABLE"}]' then 'UNAVAILABLE'
             when c.problems @> '[{"code":"OVERLAP"}]' then 'ASSIGNED_ELSEWHERE'
             when c.problems @> '[{"code":"NOT_ELIGIBLE"}]' then 'NOT_ELIGIBLE'
             when c.problems @> '[{"code":"REST"}]' then 'REST_VIOLATION'
             when c.problems @> '[{"code":"MAX_PER_DAY"}]' or c.problems @> '[{"code":"MAX_PER_WEEK"}]' then 'MAX_SHIFTS'
             else 'AVAILABLE'
           end,
           c.problems,
           (select count(*)::integer from public.assignments a where a.schedule_id = sch.id and a.user_id = c.user_id)
      from c
     order by 5, c.display_name;
end;
$$;

-- ===========================================================================
-- The batch: assign, remove, swap, lock, unlock (and "set" for undo/redo).
-- Atomic. Returns {applied, problems, inverse}; with problems and no override reason
-- nothing is changed and the app asks the scheduler to confirm.
-- ===========================================================================
create function public.apply_assignments(p_schedule uuid, p_ops jsonb, p_override_reason text default null)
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
  if p_ops is null or jsonb_typeof(p_ops) <> 'array' or jsonb_array_length(p_ops) > 3000 then
    raise exception 'send a list of at most 3000 operations' using errcode = '22023';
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

create function public.delete_schedule(p_schedule uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'SCHEDULE');
  if sch.status <> 'DRAFT' then
    raise exception 'only drafts can be deleted; archive a shared schedule instead' using errcode = '22023';
  end if;
  perform private.take_lock(p_schedule, me);
  delete from public.schedules where id = p_schedule;
  perform private.write_audit(sch.group_id, me, 'schedule.deleted', 'schedule', p_schedule,
    jsonb_build_object('name', sch.name), null);
end;
$$;

create function public.archive_schedule(p_schedule uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
begin
  select * into sch from public.schedules where id = p_schedule;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'SCHEDULE');
  if sch.status = 'ARCHIVED' then
    return;
  end if;
  if sch.status = 'DRAFT' then
    perform private.take_lock(p_schedule, me);
  end if;
  update public.schedules set status = 'ARCHIVED', locked_by = null, locked_at = null where id = p_schedule;
  perform private.write_audit(sch.group_id, me, 'schedule.archived', 'schedule', p_schedule,
    jsonb_build_object('status', sch.status), jsonb_build_object('status', 'ARCHIVED'));
end;
$$;

-- ===========================================================================
-- Needs replacement: someone already on a schedule becomes unavailable
-- ===========================================================================
create function private.flag_needs_replacement()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  r record;
begin
  for r in
    select sl.id as slot_id, sc.group_id, sc.id as schedule_id, sc.name
      from public.assignments a
      join public.schedule_slots sl on sl.id = a.slot_id
      join public.schedules sc on sc.id = sl.schedule_id
     where a.user_id = new.user_id and sc.status in ('DRAFT', 'SHARED')
       and sl.starts_at < new.ends_at and sl.ends_at > new.starts_at
  loop
    update public.schedule_slots set needs_replacement = true where id = r.slot_id;
    insert into public.notifications (user_id, type, payload)
    select m.user_id, 'needs_replacement',
           jsonb_build_object('schedule_id', r.schedule_id, 'slot_id', r.slot_id, 'group_id', r.group_id)
      from public.group_members m
     where m.group_id = r.group_id and m.status = 'ACTIVE'
       and private.has_permission(r.group_id, m.user_id, 'SCHEDULE')
       and not exists (
         select 1 from public.notifications n
          where n.user_id = m.user_id and n.type = 'needs_replacement'
            and n.payload ->> 'slot_id' = r.slot_id::text and n.read_at is null);
  end loop;
  return null;
end;
$$;
create trigger member_unavailability_flag after insert on public.member_unavailability
  for each row execute function private.flag_needs_replacement();
revoke all on function private.flag_needs_replacement() from public, anon, authenticated;

-- ===========================================================================
-- Privileges
-- ===========================================================================
revoke all on function
  public.acquire_schedule_lock(uuid),
  public.release_schedule_lock(uuid),
  public.create_schedule(uuid, text, uuid[], text, date),
  public.list_schedules(uuid),
  public.get_schedule(uuid),
  public.get_slot_candidates(uuid),
  public.apply_assignments(uuid, jsonb, text),
  public.delete_schedule(uuid),
  public.archive_schedule(uuid)
  from public, anon;
grant execute on function
  public.acquire_schedule_lock(uuid),
  public.release_schedule_lock(uuid),
  public.create_schedule(uuid, text, uuid[], text, date),
  public.list_schedules(uuid),
  public.get_schedule(uuid),
  public.get_slot_candidates(uuid),
  public.apply_assignments(uuid, jsonb, text),
  public.delete_schedule(uuid),
  public.archive_schedule(uuid)
  to authenticated;
