-- Owner request: the community's super admin (its creator, and the other community admins) can
-- create a duty with its posts, or a task, once and give it to the groups they choose. Each group
-- gets its own copy, which its admin manages from then on (the copies are the group's own; what a
-- group does with them never reaches another group). Groups of the same community can also be
-- picked directly as stakeholders of a joint schedule.

alter table public.duties add column library_id uuid;
alter table public.tasks add column library_id uuid;

create table public.community_library (
  id           uuid primary key default gen_random_uuid(),
  community_id uuid not null references public.communities (id) on delete cascade,
  kind         text not null check (kind in ('DUTY', 'TASK')),
  title        text not null check (char_length(btrim(title)) between 1 and 80),
  template     jsonb not null,
  groups       uuid[] not null default '{}',
  created_by   uuid references public.profiles (id),
  created_at   timestamptz not null default now()
);
create index community_library_community on public.community_library (community_id, created_at desc);
-- Only the functions below read or write it.
alter table public.community_library enable row level security;
revoke all on public.community_library from anon, authenticated;

alter table public.duties
  add constraint duties_library_fk foreign key (library_id) references public.community_library (id) on delete set null;
alter table public.tasks
  add constraint tasks_library_fk foreign key (library_id) references public.community_library (id) on delete set null;

-- One copy of a library duty (with its posts and shifts) in one group.
create function private.publish_duty_copy(p_group uuid, p_lib uuid, t jsonb, creator uuid, p_title text)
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

-- One copy of a library task (no people yet: the group admin chooses them).
create function private.publish_task_copy(p_group uuid, p_lib uuid, t jsonb, creator uuid, p_title text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  tid uuid;
  clean jsonb;
  timing text := t ->> 'timing';
  rr text := nullif(t ->> 'rrule', '');
  d1 date := coalesce((t ->> 'start')::date, current_date);
  d2 date := (t ->> 'end')::date;
begin
  if exists (select 1 from public.tasks where group_id = p_group and library_id = p_lib) then
    return;
  end if;
  clean := private.check_task(p_group, p_title, '[]'::jsonb, timing, d1, d2, rr, 'FIXED', '{}', '{}', null, null, 'NORMAL');
  insert into public.tasks (group_id, title, description, priority, checklist, timing, start_date, end_date,
                            rrule, assign_mode, created_by, library_id)
  values (p_group, btrim(p_title), nullif(btrim(coalesce(t ->> 'description', '')), ''), 'NORMAL', clean, timing,
          d1, d2, case when timing = 'ROUTINE' then upper(btrim(rr)) end, 'FIXED', creator, p_lib)
  returning id into tid;
  perform private.write_audit(p_group, creator, 'task.from_community', 'task', tid, null,
    jsonb_build_object('title', btrim(p_title), 'library', p_lib));
end;
$$;
revoke all on function private.publish_task_copy(uuid, uuid, jsonb, uuid, text) from public, anon, authenticated;

-- Gives a library item to groups of its community (the ones it does not have yet).
create function private.publish_library(p_lib uuid, p_groups uuid[], me uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  lib public.community_library;
  g uuid;
begin
  select * into lib from public.community_library where id = p_lib;
  foreach g in array coalesce(p_groups, '{}') loop
    if not exists (select 1 from public.groups x where x.id = g and x.community_id = lib.community_id) then
      raise exception 'every group must belong to this community' using errcode = '22023';
    end if;
    if lib.kind = 'DUTY' then
      perform private.publish_duty_copy(g, p_lib, lib.template, me, lib.title);
    else
      perform private.publish_task_copy(g, p_lib, lib.template, me, lib.title);
    end if;
    perform private.notify(a.admin_user_id, 'library_published',
      jsonb_build_object('group_id', g, 'kind', lib.kind, 'title', lib.title, 'community_id', lib.community_id))
      from public.groups a where a.id = g and a.admin_user_id <> me;
  end loop;
  update public.community_library
     set groups = (select coalesce(array_agg(distinct x), '{}') from unnest(groups || coalesce(p_groups, '{}')) x)
   where id = p_lib;
end;
$$;
revoke all on function private.publish_library(uuid, uuid[], uuid) from public, anon, authenticated;

create function public.create_library_duty(
  p_community uuid, p_title text, p_color text, p_posts jsonb, p_groups uuid[]
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
  lib uuid;
  po jsonb;
  sh jsonb;
begin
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
  insert into public.community_library (community_id, kind, title, template, created_by)
  values (p_community, 'DUTY', btrim(p_title),
          jsonb_build_object('color', p_color, 'posts', p_posts), me)
  returning id into lib;
  perform private.publish_library(lib, p_groups, me);
  return lib;
end;
$$;
revoke all on function public.create_library_duty(uuid, text, text, jsonb, uuid[]) from public, anon;
grant execute on function public.create_library_duty(uuid, text, text, jsonb, uuid[]) to authenticated;

create function public.create_library_task(
  p_community uuid, p_title text, p_description text, p_timing text, p_start date, p_end date,
  p_rrule text, p_groups uuid[]
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
  lib uuid;
begin
  if p_title is null or char_length(btrim(p_title)) not between 1 and 80 then
    raise exception 'task title must be 1 to 80 characters' using errcode = '22023';
  end if;
  insert into public.community_library (community_id, kind, title, template, created_by)
  values (p_community, 'TASK', btrim(p_title),
          jsonb_build_object('description', p_description, 'timing', p_timing,
                             'start', p_start, 'end', p_end, 'rrule', p_rrule), me)
  returning id into lib;
  perform private.publish_library(lib, p_groups, me);
  return lib;
end;
$$;
revoke all on function public.create_library_task(uuid, text, text, text, date, date, text, uuid[]) from public, anon;
grant execute on function public.create_library_task(uuid, text, text, text, date, date, text, uuid[]) to authenticated;

-- Give an existing library item to more groups.
create function public.publish_library_item(p_item uuid, p_groups uuid[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  lib public.community_library;
  me uuid;
begin
  select * into lib from public.community_library where id = p_item;
  if lib.id is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_community_admin(lib.community_id);
  perform private.publish_library(p_item, p_groups, me);
end;
$$;
revoke all on function public.publish_library_item(uuid, uuid[]) from public, anon;
grant execute on function public.publish_library_item(uuid, uuid[]) to authenticated;

create function public.list_community_library(p_community uuid)
returns table (id uuid, kind text, title text, template jsonb, groups jsonb, created_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_community_admin(p_community, true);
  return query
    select l.id, l.kind, l.title, l.template,
           coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name) order by g.name)
                       from public.groups g where g.id = any (l.groups)), '[]'::jsonb),
           l.created_at
      from public.community_library l
     where l.community_id = p_community
     order by l.created_at desc;
end;
$$;
revoke all on function public.list_community_library(uuid) from public, anon;
grant execute on function public.list_community_library(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Stakeholders of a joint schedule, chosen by the host group (no code needed).
-- ---------------------------------------------------------------------------
create function public.add_joint_stakeholders(p_schedule uuid, p_groups uuid[])
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
  g uuid;
  added integer := 0;
  cid uuid;
begin
  select * into sch from public.schedules where id = p_schedule and kind = 'JOINT';
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'JOINT_SCHEDULE');
  if sch.joint_stage <> 'COLLECTING' then
    raise exception 'the joint schedule is finalized' using errcode = '22023';
  end if;
  select community_id into cid from public.groups where id = sch.group_id;
  foreach g in array coalesce(p_groups, '{}') loop
    if g = sch.group_id then
      continue;
    end if;
    if not exists (select 1 from public.groups x where x.id = g and x.community_id = cid) then
      raise exception 'stakeholders must be groups of the same community' using errcode = '22023';
    end if;
    insert into public.joint_participants (schedule_id, group_id, status, joined_by)
    values (p_schedule, g, 'JOINED', me)
    on conflict (schedule_id, group_id) do update set status = 'JOINED';
    added := added + 1;
    insert into public.notifications (user_id, type, payload)
    select m.user_id, 'joint_invited', jsonb_build_object(
             'schedule_id', p_schedule, 'schedule_name', sch.name, 'group_id', g,
             'host_group', (select name from public.groups where id = sch.group_id))
      from public.group_members m
     where m.group_id = g and m.status = 'ACTIVE' and private.has_permission(g, m.user_id, 'JOINT_SCHEDULE');
  end loop;
  perform private.write_audit(sch.group_id, me, 'joint.stakeholders_added', 'schedule', p_schedule, null,
    jsonb_build_object('groups', p_groups));
  return added;
end;
$$;
revoke all on function public.add_joint_stakeholders(uuid, uuid[]) from public, anon;
grant execute on function public.add_joint_stakeholders(uuid, uuid[]) to authenticated;

-- The host takes a stakeholder off again, as long as that group placed nobody.
create function public.remove_joint_stakeholder(p_schedule uuid, p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sch public.schedules;
  me uuid;
begin
  select * into sch from public.schedules where id = p_schedule and kind = 'JOINT';
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_permission(sch.group_id, 'JOINT_SCHEDULE');
  if p_group = sch.group_id then
    raise exception 'the host group cannot be removed' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from public.assignments a
     where a.schedule_id = p_schedule and a.member_group_id = p_group
  ) then
    raise exception 'that group already placed people on the schedule' using errcode = 'P0001';
  end if;
  delete from public.joint_participants where schedule_id = p_schedule and group_id = p_group;
end;
$$;
revoke all on function public.remove_joint_stakeholder(uuid, uuid) from public, anon;
grant execute on function public.remove_joint_stakeholder(uuid, uuid) to authenticated;
