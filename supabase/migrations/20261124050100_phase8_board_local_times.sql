-- The board also carries each shift's local start and end time (HH:MM in the group's time zone).
-- ===========================================================================

-- The whole board: schedule details plus every slot with who is in it.
create or replace function public.get_schedule(p_schedule uuid)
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
        'start_local', to_char(sl.starts_at at time zone g.timezone, 'HH24:MI'),
        'end_local', to_char(sl.ends_at at time zone g.timezone, 'HH24:MI'),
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


-- Problems carry a readable local time ("Tue 01 Dec 14:00-22:00") so the app never converts time zones.
create or replace function private.assignment_problems(p_slot uuid, p_user uuid)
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
      'code', 'UNAVAILABLE', 'kind', r.kind, 'starts_at', r.starts_at, 'ends_at', r.ends_at,
      'until', to_char(r.ends_at at time zone g.timezone, 'DD Mon')));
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
          'when', to_char(r.starts_at at time zone g.timezone, 'Dy DD Mon HH24:MI') || '-' || to_char(r.ends_at at time zone g.timezone, 'HH24:MI'),
          'post_name', case when own then r.post_name end, 'shift_name', case when own then r.shift_name end));
      end if;
    elsif rest > 0 and not rest_done
          and r.ends_at > sl.starts_at - make_interval(hours => rest::integer)
          and r.starts_at < sl.ends_at + make_interval(hours => rest::integer) then
      rest_done := true;
      out := out || jsonb_build_array(jsonb_build_object(
        'code', 'REST', 'hours', rest, 'group_name', r.group_name, 'starts_at', r.starts_at, 'ends_at', r.ends_at,
        'when', to_char(r.starts_at at time zone g.timezone, 'Dy DD Mon HH24:MI') || '-' || to_char(r.ends_at at time zone g.timezone, 'HH24:MI')));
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


revoke all on function public.get_schedule(uuid) from public, anon;
grant execute on function public.get_schedule(uuid) to authenticated;
