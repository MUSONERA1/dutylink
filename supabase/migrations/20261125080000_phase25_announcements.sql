-- Owner request: the community super admin sends an announcement to the admins of chosen groups
-- of the community. Each of those group admins can forward it to the members of their own group
-- (the members see it in the group's announcements area) or write a new announcement for their
-- group. Members only ever see announcements of their own groups.

create table public.announcements (
  id           uuid primary key default gen_random_uuid(),
  community_id uuid references public.communities (id) on delete cascade,
  -- null: sent by the community admin to the group admins; set: the announcement of one group
  group_id     uuid references public.groups (id) on delete cascade,
  -- the community announcement a group announcement was forwarded from
  source_id    uuid references public.announcements (id) on delete set null,
  title        text not null check (char_length(btrim(title)) between 1 and 80),
  body         text not null check (char_length(btrim(body)) between 1 and 2000),
  created_by   uuid references public.profiles (id),
  created_at   timestamptz not null default now(),
  check ((group_id is null and community_id is not null) or group_id is not null)
);
create index announcements_group on public.announcements (group_id, created_at desc);
create index announcements_community on public.announcements (community_id, created_at desc) where group_id is null;
create unique index announcements_forwarded on public.announcements (source_id, group_id) where source_id is not null;

create table public.announcement_targets (
  announcement_id uuid not null references public.announcements (id) on delete cascade,
  group_id        uuid not null references public.groups (id) on delete cascade,
  primary key (announcement_id, group_id)
);

-- Only the functions below read or write them.
alter table public.announcements enable row level security;
alter table public.announcement_targets enable row level security;
revoke all on public.announcements, public.announcement_targets from anon, authenticated;

create function private.announce_validate(p_title text, p_body text)
returns void
language plpgsql
as $$
begin
  if p_title is null or char_length(btrim(p_title)) not between 1 and 80 then
    raise exception 'title must be 1 to 80 characters' using errcode = '22023';
  end if;
  if p_body is null or char_length(btrim(p_body)) not between 1 and 2000 then
    raise exception 'the message must be 1 to 2000 characters' using errcode = '22023';
  end if;
end;
$$;
revoke all on function private.announce_validate(text, text) from public, anon, authenticated;

-- Tells every active member of the group (except the sender) about a group announcement.
create function private.notify_group_announcement(p_group uuid, p_ann uuid, p_title text, p_except uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications (user_id, type, payload)
  select m.user_id, 'group_announcement',
         jsonb_build_object('group_id', p_group, 'announcement_id', p_ann, 'title', p_title,
                            'group_name', (select name from public.groups where id = p_group))
    from public.group_members m
   where m.group_id = p_group and m.status = 'ACTIVE' and m.user_id <> p_except;
$$;
revoke all on function private.notify_group_announcement(uuid, uuid, text, uuid) from public, anon, authenticated;

-- The community admin sends to the admins of the chosen groups.
create function public.send_community_announcement(
  p_community uuid, p_title text, p_body text, p_groups uuid[]
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_community_admin(p_community);
  ann uuid;
  g uuid;
begin
  perform private.announce_validate(p_title, p_body);
  if p_groups is null or cardinality(p_groups) = 0 then
    raise exception 'choose at least one group' using errcode = '22023';
  end if;
  foreach g in array p_groups loop
    if not exists (select 1 from public.groups x where x.id = g and x.community_id = p_community) then
      raise exception 'every group must belong to this community' using errcode = '22023';
    end if;
  end loop;
  insert into public.announcements (community_id, title, body, created_by)
  values (p_community, btrim(p_title), btrim(p_body), me)
  returning id into ann;
  insert into public.announcement_targets (announcement_id, group_id)
  select ann, x from (select distinct unnest(p_groups) as x) d;
  perform private.notify(a.admin_user_id, 'announcement_received',
    jsonb_build_object('announcement_id', ann, 'community_id', p_community, 'title', btrim(p_title),
                       'group_id', a.id, 'group_name', a.name))
    from public.groups a where a.id = any (p_groups) and a.admin_user_id <> me;
  return ann;
end;
$$;
revoke all on function public.send_community_announcement(uuid, text, text, uuid[]) from public, anon;
grant execute on function public.send_community_announcement(uuid, text, text, uuid[]) to authenticated;

-- What a community admin sent (all of it), or what reached the groups a person is admin of.
-- Anyone else gets an empty list.
create function public.list_community_announcements(p_community uuid)
returns table (
  id uuid, title text, body text, created_at timestamptz, author_name text, mine boolean, groups jsonb
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  is_admin boolean;
begin
  if me is null or not private.is_community_member(p_community, me) then
    raise exception 'not found' using errcode = 'PT404';
  end if;
  is_admin := private.is_community_admin(p_community, me);
  return query
    select a.id, a.title, a.body, a.created_at,
           (select p.display_name from public.profiles p where p.id = a.created_by),
           is_admin,
           coalesce((
             select jsonb_agg(jsonb_build_object(
                      'id', g.id, 'name', g.name,
                      'forwarded', exists (select 1 from public.announcements f
                                            where f.source_id = a.id and f.group_id = g.id))
                    order by g.name)
               from public.announcement_targets t
               join public.groups g on g.id = t.group_id
              where t.announcement_id = a.id and (is_admin or g.admin_user_id = me)
           ), '[]'::jsonb)
      from public.announcements a
     where a.community_id = p_community and a.group_id is null
       and (is_admin or exists (
             select 1 from public.announcement_targets t
               join public.groups g on g.id = t.group_id
              where t.announcement_id = a.id and g.admin_user_id = me))
     order by a.created_at desc;
end;
$$;
revoke all on function public.list_community_announcements(uuid) from public, anon;
grant execute on function public.list_community_announcements(uuid) to authenticated;

-- The group admin forwards a community announcement to the members of their group.
create function public.forward_announcement(p_announcement uuid, p_group uuid, p_note text default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_admin(p_group);
  src public.announcements;
  fwd uuid;
begin
  select * into src from public.announcements where id = p_announcement and group_id is null;
  if src.id is null or not exists (
    select 1 from public.announcement_targets t where t.announcement_id = p_announcement and t.group_id = p_group
  ) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select id into fwd from public.announcements where source_id = p_announcement and group_id = p_group;
  if fwd is not null then
    return fwd; -- already forwarded
  end if;
  insert into public.announcements (community_id, group_id, source_id, title, body, created_by)
  values (src.community_id, p_group, p_announcement, src.title,
          case when nullif(btrim(coalesce(p_note, '')), '') is null then src.body
               else btrim(p_note) || E'\n\n' || src.body end,
          me)
  returning id into fwd;
  perform private.notify_group_announcement(p_group, fwd, src.title, me);
  perform private.write_audit(p_group, me, 'announcement.forwarded', 'announcement', fwd, null,
    jsonb_build_object('source', p_announcement));
  return fwd;
end;
$$;
revoke all on function public.forward_announcement(uuid, uuid, text) from public, anon;
grant execute on function public.forward_announcement(uuid, uuid, text) to authenticated;

-- The group admin writes a new announcement for their own group.
create function public.send_group_announcement(p_group uuid, p_title text, p_body text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_admin(p_group);
  ann uuid;
begin
  perform private.announce_validate(p_title, p_body);
  insert into public.announcements (community_id, group_id, title, body, created_by)
  values ((select community_id from public.groups where id = p_group), p_group, btrim(p_title), btrim(p_body), me)
  returning id into ann;
  perform private.notify_group_announcement(p_group, ann, btrim(p_title), me);
  perform private.write_audit(p_group, me, 'announcement.sent', 'announcement', ann, null, '{}'::jsonb);
  return ann;
end;
$$;
revoke all on function public.send_group_announcement(uuid, text, text) from public, anon;
grant execute on function public.send_group_announcement(uuid, text, text) to authenticated;

-- The announcements area of a group: every active member reads it.
create function public.list_group_announcements(p_group uuid)
returns table (
  id uuid, title text, body text, created_at timestamptz, author_name text, from_community boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_member(p_group);
  return query
    select a.id, a.title, a.body, a.created_at,
           (select p.display_name from public.profiles p where p.id = a.created_by),
           a.source_id is not null
      from public.announcements a
     where a.group_id = p_group
     order by a.created_at desc;
end;
$$;
revoke all on function public.list_group_announcements(uuid) from public, anon;
grant execute on function public.list_group_announcements(uuid) to authenticated;
