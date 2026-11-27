-- Brief 4.4 / V-3 / FR-18: the community admin sees the shared schedules and the coverage of every group of
-- the community, read-only, never their chats, drafts or tasks. A community overview for the admin
-- shows, for today in each group's own time: how many places are required, how many are filled, how
-- many are still open, who is away (sick, break, leave) and which places need a replacement.

-- Shared schedules of the groups of a community are readable by the community admins. Drafts are not.
create or replace function private.can_view_schedule(p_schedule uuid, p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.schedules s
     where s.id = p_schedule and p_user is not null and (
       (s.kind = 'GROUP'
        and private.is_member(s.group_id, p_user)
        and (s.status <> 'DRAFT' or private.has_permission(s.group_id, p_user, 'SCHEDULE')))
       or
       (s.kind = 'JOINT' and (
          private.has_permission(s.group_id, p_user, 'SCHEDULE')
          or exists (select 1 from public.joint_participants p
                      where p.schedule_id = s.id and p.status = 'JOINED'
                        and private.has_permission(p.group_id, p_user, 'JOINT_SCHEDULE'))
          or exists (select 1 from public.joint_participants p
                      where p.schedule_id = s.id and p.shared_at is not null
                        and private.is_member(p.group_id, p_user))
       ))
       or
       -- the community admin: shared schedules only, read-only
       (s.status = 'SHARED' and exists (
          select 1 from public.groups g
           where g.id = s.group_id and g.community_id is not null
             and private.is_community_admin(g.community_id, p_user)))
     )
  );
$$;
revoke all on function private.can_view_schedule(uuid, uuid) from public, anon, authenticated;

-- The shared schedules of the groups of a community (community admins only).
create function public.list_community_schedules(p_community uuid)
returns table (
  id uuid, group_id uuid, group_name text, name text, kind text, start_date date, end_date date,
  slot_count integer, filled_count integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_community_admin(p_community, true);
  return query
    select s.id, s.group_id, g.name, s.name, s.kind, s.start_date, s.end_date,
           (select count(*)::integer from public.schedule_slots x where x.schedule_id = s.id),
           (select count(*)::integer from public.assignments a where a.schedule_id = s.id)
      from public.schedules s
      join public.groups g on g.id = s.group_id
     where g.community_id = p_community and s.status = 'SHARED'
     order by s.start_date desc, g.name;
end;
$$;
revoke all on function public.list_community_schedules(uuid) from public, anon;
grant execute on function public.list_community_schedules(uuid) to authenticated;

-- The community at a glance, today in each group's own time zone. Only numbers: no content of a group.
create function public.community_overview(p_community uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  groups_json jsonb;
begin
  perform private.require_community_admin(p_community, true);
  select coalesce(jsonb_agg(row_to_json(x)::jsonb order by x.name), '[]'::jsonb) into groups_json
    from (
      select g.id, g.name, p.display_name as admin_name,
             (select count(*)::integer from public.group_members m where m.group_id = g.id and m.status = 'ACTIVE') as members,
             c.required, c.filled, (c.required - c.filled) as open_places,
             (select count(distinct u.user_id)::integer
                from public.member_unavailability u
                join public.group_members m on m.group_id = u.group_id and m.user_id = u.user_id and m.status = 'ACTIVE'
               where u.group_id = g.id and now() >= u.starts_at and now() < u.ends_at) as away,
             (select count(*)::integer
                from public.schedule_slots sl
                join public.schedules s on s.id = sl.schedule_id and s.status = 'SHARED'
               where s.group_id = g.id and sl.needs_replacement
                 and sl.slot_date >= (now() at time zone g.timezone)::date) as needs_replacement,
             (select count(*)::integer from public.schedules s
               where s.group_id = g.id and s.status = 'SHARED'
                 and (now() at time zone g.timezone)::date between s.start_date and s.end_date) as schedules_today
        from public.groups g
        join public.profiles p on p.id = g.admin_user_id
        cross join lateral (
          select count(*)::integer as required,
                 (count(*) filter (where exists (select 1 from public.assignments a where a.slot_id = sl.id)))::integer as filled
            from public.schedule_slots sl
            join public.schedules s on s.id = sl.schedule_id and s.status = 'SHARED'
           where s.group_id = g.id and sl.slot_date = (now() at time zone g.timezone)::date
        ) c
       where g.community_id = p_community
    ) x;
  return jsonb_build_object(
    'groups', groups_json,
    'totals', jsonb_build_object(
      'groups', jsonb_array_length(groups_json),
      'members', coalesce((select sum((e ->> 'members')::integer) from jsonb_array_elements(groups_json) e), 0),
      'required', coalesce((select sum((e ->> 'required')::integer) from jsonb_array_elements(groups_json) e), 0),
      'filled', coalesce((select sum((e ->> 'filled')::integer) from jsonb_array_elements(groups_json) e), 0),
      'open_places', coalesce((select sum((e ->> 'open_places')::integer) from jsonb_array_elements(groups_json) e), 0),
      'away', coalesce((select sum((e ->> 'away')::integer) from jsonb_array_elements(groups_json) e), 0),
      'needs_replacement', coalesce((select sum((e ->> 'needs_replacement')::integer) from jsonb_array_elements(groups_json) e), 0)));
end;
$$;
revoke all on function public.community_overview(uuid) from public, anon;
grant execute on function public.community_overview(uuid) to authenticated;
