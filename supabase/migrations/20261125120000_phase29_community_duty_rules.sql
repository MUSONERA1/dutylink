-- Owner request: a duty given by the community is the community's. In their scheduling the group
-- admins can switch a post off and on and change the number of people on a shift, but cannot add
-- or remove posts or shifts, or change their names and hours. Only the community admin does that
-- (the functions that give or edit a community duty open the door for themselves).

create or replace function private.publish_duty_copy(p_group uuid, p_lib uuid, t jsonb, creator uuid, p_title text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  did uuid;
  pid uuid;
  po jsonb;
  sh jsonb;
  pi integer := 0;
  si integer;
begin
  perform set_config('dutylink.community_edit', 'on', true);
  if exists (select 1 from public.duties where group_id = p_group and library_id = p_lib) then
    return; -- already given to this group
  end if;
  if exists (select 1 from public.duties where group_id = p_group and lower(btrim(name)) = lower(btrim(p_title))) then
    raise exception 'the group % already has a duty called %', (select name from public.groups where id = p_group), p_title
      using errcode = 'P0001';
  end if;
  insert into public.duties (group_id, name, description, color, start_date, created_by, library_id)
  values (p_group, btrim(p_title), nullif(btrim(coalesce(t ->> 'description', '')), ''),
          coalesce(nullif(t ->> 'color', ''), '#1B3168'), current_date, creator, p_lib)
  returning id into did;
  for po in select * from jsonb_array_elements(coalesce(t -> 'posts', '[]'::jsonb)) loop
    insert into public.posts (duty_id, group_id, name, rrule, starts_on, sort_order)
    values (did, p_group, btrim(po ->> 'name'), 'FREQ=DAILY', current_date, pi)
    returning id into pid;
    pi := pi + 1;
    si := 0;
    for sh in select * from jsonb_array_elements(coalesce(po -> 'shifts', '[]'::jsonb)) loop
      insert into public.shifts (post_id, group_id, name, start_time, end_time, manpower, sort_order)
      values (pid, p_group, btrim(sh ->> 'name'), (sh ->> 'start')::time, (sh ->> 'end')::time,
              (sh ->> 'manpower')::integer, si);
      si := si + 1;
    end loop;
  end loop;
  perform private.write_audit(p_group, creator, 'duty.from_community', 'duty', did, null,
    jsonb_build_object('name', btrim(p_title), 'library', p_lib));
end;
$$;
revoke all on function private.publish_duty_copy(uuid, uuid, jsonb, uuid, text) from public, anon, authenticated;

create or replace function private.rewrite_duty_copy(d uuid, g uuid, t jsonb, p_title text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  pid uuid;
  po jsonb;
  sh jsonb;
  pi integer := 0;
  si integer;
  was_off text[];
begin
  perform set_config('dutylink.community_edit', 'on', true);
  update public.duties
     set name = btrim(p_title), color = coalesce(nullif(t ->> 'color', ''), color)
   where id = d;
  select coalesce(array_agg(lower(btrim(name))), '{}') into was_off
    from public.posts where duty_id = d and not enabled;
  delete from public.posts where duty_id = d;
  for po in select * from jsonb_array_elements(coalesce(t -> 'posts', '[]'::jsonb)) loop
    insert into public.posts (duty_id, group_id, name, rrule, starts_on, sort_order, enabled)
    values (d, g, btrim(po ->> 'name'), 'FREQ=DAILY', current_date, pi,
            not (lower(btrim(po ->> 'name')) = any (was_off)))
    returning id into pid;
    pi := pi + 1;
    si := 0;
    for sh in select * from jsonb_array_elements(coalesce(po -> 'shifts', '[]'::jsonb)) loop
      insert into public.shifts (post_id, group_id, name, start_time, end_time, manpower, sort_order)
      values (pid, g, btrim(sh ->> 'name'), (sh ->> 'start')::time, (sh ->> 'end')::time,
              (sh ->> 'manpower')::integer, si);
      si := si + 1;
    end loop;
  end loop;
end;
$$;
revoke all on function private.rewrite_duty_copy(uuid, uuid, jsonb, text) from public, anon, authenticated;

create function private.guard_community_duty()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  lib uuid;
  did uuid;
  old_j jsonb;
  new_j jsonb;
begin
  if current_setting('dutylink.community_edit', true) = 'on' then
    return coalesce(new, old);
  end if;
  if tg_table_name = 'posts' then
    did := coalesce(new.duty_id, old.duty_id);
  else
    select p.duty_id into did from public.posts p where p.id = coalesce(new.post_id, old.post_id);
  end if;
  select d.library_id into lib from public.duties d where d.id = did;
  if lib is null then
    return coalesce(new, old); -- an ordinary duty, or the duty itself is being deleted
  end if;
  if tg_op = 'UPDATE' then
    if tg_table_name = 'posts' then
      old_j := to_jsonb(old) - 'enabled' - 'updated_at';
      new_j := to_jsonb(new) - 'enabled' - 'updated_at';
    else
      old_j := to_jsonb(old) - 'manpower' - 'updated_at' - 'crosses_midnight';
      new_j := to_jsonb(new) - 'manpower' - 'updated_at' - 'crosses_midnight';
    end if;
    if old_j = new_j then
      return new;
    end if;
  end if;
  raise exception 'this duty comes from the community: you can switch its posts on or off and change the number of people, but not add, remove or rename posts and shifts'
    using errcode = 'P0001';
end;
$$;
revoke all on function private.guard_community_duty() from public, anon, authenticated;

create trigger posts_community_guard before insert or update or delete on public.posts
  for each row execute function private.guard_community_duty();
create trigger shifts_community_guard before insert or update or delete on public.shifts
  for each row execute function private.guard_community_duty();

-- The app hides what a community duty does not allow.
create or replace function public.get_duty_tree(p_group uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_member(p_group);
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', d.id, 'name', d.name, 'description', d.description, 'color', d.color,
      'start_date', d.start_date, 'end_date', d.end_date, 'enabled', d.enabled,
      'is_joint', d.is_joint, 'from_community', d.library_id is not null,
      'posts', coalesce((
        select jsonb_agg(jsonb_build_object(
          'id', p.id, 'name', p.name, 'description', p.description, 'location', p.location,
          'enabled', p.enabled, 'rrule', p.rrule, 'starts_on', p.starts_on, 'ends_on', p.ends_on,
          'ex_dates', to_jsonb(p.ex_dates), 'restriction', p.restriction,
          'shifts', coalesce((
            select jsonb_agg(jsonb_build_object(
              'id', s.id, 'name', s.name, 'start_time', to_char(s.start_time, 'HH24:MI'),
              'end_time', to_char(s.end_time, 'HH24:MI'), 'crosses_midnight', s.crosses_midnight,
              'manpower', s.manpower, 'rrule_override', s.rrule_override
            ) order by s.sort_order, s.start_time)
            from public.shifts s where s.post_id = p.id), '[]'::jsonb)
        ) order by p.sort_order, p.name)
        from public.posts p where p.duty_id = d.id), '[]'::jsonb)
    ) order by d.name)
    from public.duties d where d.group_id = p_group), '[]'::jsonb);
end;
$$;
