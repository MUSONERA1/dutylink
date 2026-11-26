-- Owner request: the community admin opens a duty or task they made for the groups, edits it and
-- saves. Every group's copy is updated too. A duty copy a group already used in a schedule keeps
-- its posts (so no schedule changes under the group's feet); that group's admin is told.

create function private.rewrite_duty_copy(d uuid, g uuid, t jsonb, p_title text)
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
begin
  update public.duties
     set name = btrim(p_title), color = coalesce(nullif(t ->> 'color', ''), color)
   where id = d;
  delete from public.posts where duty_id = d;
  for po in select * from jsonb_array_elements(coalesce(t -> 'posts', '[]'::jsonb)) loop
    insert into public.posts (duty_id, group_id, name, rrule, starts_on, sort_order)
    values (d, g, btrim(po ->> 'name'), 'FREQ=DAILY', current_date, pi)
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

create function public.update_library_duty(p_item uuid, p_title text, p_color text, p_posts jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  lib public.community_library;
  me uuid;
  c record;
  po jsonb;
  sh jsonb;
  tpl jsonb;
  updated integer := 0;
begin
  select * into lib from public.community_library where id = p_item and kind = 'DUTY';
  if lib.id is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_community_admin(lib.community_id);
  if p_title is null or char_length(btrim(p_title)) not between 1 and 60 then
    raise exception 'duty name must be 1 to 60 characters' using errcode = '22023';
  end if;
  if p_color is null or p_color !~ '^#[0-9A-Fa-f]{6}$' then
    raise exception 'colour must look like #1B3168' using errcode = '22023';
  end if;
  if jsonb_typeof(p_posts) <> 'array' or jsonb_array_length(p_posts) not between 1 and 50 then
    raise exception 'a duty needs 1 to 50 posts' using errcode = '22023';
  end if;
  for po in select * from jsonb_array_elements(p_posts) loop
    if char_length(btrim(coalesce(po ->> 'name', ''))) not between 1 and 60 then
      raise exception 'post name must be 1 to 60 characters' using errcode = '22023';
    end if;
    if jsonb_typeof(po -> 'shifts') <> 'array' or jsonb_array_length(po -> 'shifts') not between 1 and 12 then
      raise exception 'every post needs 1 to 12 shifts' using errcode = '22023';
    end if;
    for sh in select * from jsonb_array_elements(po -> 'shifts') loop
      if char_length(btrim(coalesce(sh ->> 'name', ''))) not between 1 and 60
         or (sh ->> 'start')::time = (sh ->> 'end')::time
         or (sh ->> 'manpower')::integer not between 1 and 500 then
        raise exception 'check the shifts: a name, different start and end hours, 1 to 500 people'
          using errcode = '22023';
      end if;
    end loop;
  end loop;
  tpl := jsonb_build_object('color', p_color, 'posts', p_posts);
  update public.community_library set title = btrim(p_title), template = tpl where id = p_item;
  for c in select d.id, d.group_id from public.duties d where d.library_id = p_item loop
    if exists (select 1 from public.schedule_slots s where s.duty_id = c.id) then
      -- used in a schedule: keep the posts, tell the group admin
      perform private.notify(a.admin_user_id, 'library_updated',
        jsonb_build_object('group_id', c.group_id, 'title', btrim(p_title), 'kept', true))
        from public.groups a where a.id = c.group_id;
    else
      perform private.rewrite_duty_copy(c.id, c.group_id, tpl, p_title);
      updated := updated + 1;
    end if;
  end loop;
  return updated;
end;
$$;
revoke all on function public.update_library_duty(uuid, text, text, jsonb) from public, anon;
grant execute on function public.update_library_duty(uuid, text, text, jsonb) to authenticated;

create function public.update_library_task(
  p_item uuid, p_title text, p_description text, p_timing text, p_start date, p_end date, p_rrule text
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  lib public.community_library;
  me uuid;
  c record;
  updated integer := 0;
begin
  select * into lib from public.community_library where id = p_item and kind = 'TASK';
  if lib.id is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_community_admin(lib.community_id);
  if p_title is null or char_length(btrim(p_title)) not between 1 and 80 then
    raise exception 'task title must be 1 to 80 characters' using errcode = '22023';
  end if;
  update public.community_library
     set title = btrim(p_title),
         template = jsonb_build_object('description', p_description, 'timing', p_timing,
                                       'start', p_start, 'end', p_end, 'rrule', p_rrule)
   where id = p_item;
  for c in select t.id, t.group_id from public.tasks t where t.library_id = p_item loop
    perform private.check_task(c.group_id, p_title, '[]'::jsonb, p_timing, p_start, p_end, p_rrule,
                               'FIXED', '{}', '{}', null, null, 'NORMAL');
    update public.tasks
       set title = btrim(p_title),
           description = nullif(btrim(coalesce(p_description, '')), ''),
           timing = p_timing, start_date = p_start, end_date = p_end,
           rrule = case when p_timing = 'ROUTINE' then upper(btrim(p_rrule)) end
     where id = c.id;
    updated := updated + 1;
  end loop;
  return updated;
end;
$$;
revoke all on function public.update_library_task(uuid, text, text, text, date, date, text) from public, anon;
grant execute on function public.update_library_task(uuid, text, text, text, date, date, text) to authenticated;
