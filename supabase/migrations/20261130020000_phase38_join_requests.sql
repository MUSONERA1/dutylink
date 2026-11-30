-- Owner request (2026-11-30): joining a group with its QR code or invite link is always a request that
-- is accepted first; nobody joins directly with a link, in a community or not.
--   * In a group of a community, only the group admin makes, shows or stops the link and accepts the
--     requests. In a group outside a community, the leaders who manage members may too (as before).
--   * The person asking sees which group the link opens before asking, and may add a note for the admin.

alter table public.invitations
  add column note text check (note is null or char_length(note) <= 300);

-- Who handles a group's invite link and the requests it brings.
create function private.can_handle_join(gid uuid, uid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when (select g.community_id from public.groups g where g.id = gid) is not null
      then private.is_group_admin(gid, uid)
    else private.can_manage_members(gid, uid)
  end;
$$;

create function private.require_join_handler(gid uuid)
returns uuid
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
  if not private.can_handle_join(gid, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  return me;
end;
$$;
revoke all on function private.can_handle_join(uuid, uuid), private.require_join_handler(uuid)
  from public, anon, authenticated;

create or replace function public.create_invite_link(p_group uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_join_handler(p_group);
  tok text := 'jl' || replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
begin
  update public.group_invite_links set revoked_at = now()
   where group_id = p_group and revoked_at is null;
  insert into public.group_invite_links (group_id, token, created_by) values (p_group, tok, me);
  perform private.write_audit(p_group, me, 'invite_link.created', 'group', p_group);
  return tok;
end;
$$;

create or replace function public.get_invite_link(p_group uuid)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_join_handler(p_group);
  return (select token from public.group_invite_links where group_id = p_group and revoked_at is null);
end;
$$;

create or replace function public.revoke_invite_link(p_group uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_join_handler(p_group);
begin
  update public.group_invite_links set revoked_at = now()
   where group_id = p_group and revoked_at is null;
  perform private.write_audit(p_group, me, 'invite_link.revoked', 'group', p_group);
end;
$$;

-- What a link opens, shown before asking: the group, its community, its admin, how many members.
create function public.preview_invite_link(p_token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  g public.groups;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  select gr.* into g
    from public.group_invite_links l join public.groups gr on gr.id = l.group_id
   where l.token = p_token and l.revoked_at is null;
  if not found or exists (
    select 1 from public.blocks b
     where (b.blocker_id = me and b.blocked_id = g.admin_user_id) or (b.blocker_id = g.admin_user_id and b.blocked_id = me)
  ) then
    raise exception 'invalid or expired link' using errcode = 'P0001';
  end if;
  return jsonb_build_object(
    'group_id', g.id,
    'group_name', g.name,
    'community_name', (select c.name from public.communities c where c.id = g.community_id),
    'admin_name', (select p.display_name from public.profiles p where p.id = g.admin_user_id),
    'member_count', (select count(*) from public.group_members m where m.group_id = g.id and m.status = 'ACTIVE'),
    'is_member', private.is_member(g.id, me),
    'pending', exists (select 1 from public.invitations i
                        where i.group_id = g.id and i.invited_user_id = me
                          and i.type = 'LINK_REQUEST' and i.status = 'PENDING'));
end;
$$;
revoke all on function public.preview_invite_link(text) from public, anon;
grant execute on function public.preview_invite_link(text) to authenticated;

-- Using the link sends a request (with an optional note); the people who handle it are told.
drop function public.join_via_link(text);
create function public.join_via_link(p_token text, p_note text default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  gid uuid;
  gname text;
  admin uuid;
  req uuid;
  v_note text := nullif(btrim(coalesce(p_note, '')), '');
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if not exists (select 1 from public.profiles where id = me and deleted_at is null and display_name <> '') then
    raise exception 'finish your profile first' using errcode = 'P0001';
  end if;
  if v_note is not null and char_length(v_note) > 300 then
    raise exception 'the note is too long' using errcode = '22023';
  end if;

  select l.group_id, g.name, g.admin_user_id into gid, gname, admin
    from public.group_invite_links l
    join public.groups g on g.id = l.group_id
   where l.token = p_token and l.revoked_at is null;
  if gid is null then
    raise exception 'invalid or expired link' using errcode = 'P0001';
  end if;
  if private.is_member(gid, me) then
    raise exception 'you are already a member of this group' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from public.blocks b
     where (b.blocker_id = me and b.blocked_id = admin) or (b.blocker_id = admin and b.blocked_id = me)
  ) then
    raise exception 'invalid or expired link' using errcode = 'P0001';
  end if;

  insert into public.invitations (group_id, invited_user_id, invited_by_id, type, note)
  values (gid, me, me, 'LINK_REQUEST', v_note)
  on conflict (group_id, invited_user_id) where status = 'PENDING' do nothing
  returning id into req;

  if req is null then
    -- Asked before and still waiting: keep that request, with the newest note.
    select id into req from public.invitations
     where group_id = gid and invited_user_id = me and status = 'PENDING';
    if v_note is not null then
      update public.invitations set note = v_note, updated_at = now() where id = req;
    end if;
  else
    insert into public.notifications (user_id, type, payload)
    select m.user_id, 'group.join_request',
           jsonb_build_object('group_id', gid, 'group_name', gname, 'user_id', me,
                              'name', (select display_name from public.profiles where id = me))
      from public.group_members m
     where m.group_id = gid and m.status = 'ACTIVE' and private.can_handle_join(gid, m.user_id);
    perform private.write_audit(gid, me, 'join_request.created', 'profile', me);
  end if;
  return req;
end;
$$;
revoke all on function public.join_via_link(text, text) from public, anon;
grant execute on function public.join_via_link(text, text) to authenticated;

drop function public.list_join_requests(uuid);
create function public.list_join_requests(p_group uuid)
returns table (id uuid, user_id uuid, display_name text, photo_url text, created_at timestamptz, note text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform private.require_join_handler(p_group);
  return query
    select i.id, i.invited_user_id, p.display_name, p.photo_url, i.created_at, i.note
      from public.invitations i
      join public.profiles p on p.id = i.invited_user_id
     where i.group_id = p_group and i.type = 'LINK_REQUEST' and i.status = 'PENDING'
     order by i.created_at;
end;
$$;
revoke all on function public.list_join_requests(uuid) from public, anon;
grant execute on function public.list_join_requests(uuid) to authenticated;

create or replace function public.decide_join_request(p_request uuid, p_approve boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  req public.invitations;
begin
  select * into req from public.invitations
   where id = p_request and type = 'LINK_REQUEST' and status = 'PENDING' for update;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  perform private.require_join_handler(req.group_id);

  if p_approve then
    insert into public.group_members (group_id, user_id, status, joined_at)
    values (req.group_id, req.invited_user_id, 'ACTIVE', now())
    on conflict (group_id, user_id)
    do update set status = 'ACTIVE', joined_at = now(), role_id = null, rank_title = null;
    update public.invitations set status = 'APPROVED', decided_at = now() where id = req.id;
    perform private.write_audit(req.group_id, me, 'join_request.approved', 'profile', req.invited_user_id);
    perform private.notify(req.invited_user_id, 'group.join_approved',
      jsonb_build_object('group_id', req.group_id));
  else
    update public.invitations set status = 'REJECTED', decided_at = now() where id = req.id;
    perform private.write_audit(req.group_id, me, 'join_request.rejected', 'profile', req.invited_user_id);
  end if;
end;
$$;

-- ===========================================================================
-- "Needs your attention": join requests go to the people who handle them.
-- ===========================================================================
create or replace function public.my_attention()
returns table (kind text, group_id uuid, group_name text, item_count integer, first_date date)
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
  return query
  with mine as (
    select g.id, g.name, g.timezone, (now() at time zone g.timezone)::date as today
      from public.groups g
      join public.group_members m on m.group_id = g.id and m.user_id = me and m.status = 'ACTIVE'
  )
  select x.kind, x.group_id, x.group_name, x.n::integer, x.first_date
    from (
      select 'join_requests' as kind, g.id as group_id, g.name as group_name, count(*) as n,
             null::date as first_date, 1 as rank
        from mine g join public.invitations i on i.group_id = g.id
       where i.type = 'LINK_REQUEST' and i.status = 'PENDING' and i.expires_at > now()
         and private.can_handle_join(g.id, me)
       group by g.id, g.name
      union all
      select 'availability_requests', g.id, g.name, count(*), min(r.starts_on), 2
        from mine g join public.availability_requests r on r.group_id = g.id
       where (r.status = 'PENDING' or (r.status = 'APPROVED' and r.back_requested_at is not null))
         and private.can_decide_request(r, me)
       group by g.id, g.name
      union all
      select 'open_places', g.id, g.name, count(*), min(sl.slot_date), 3
        from mine g
        join public.schedules s on s.group_id = g.id and s.status = 'SHARED'
        join public.schedule_slots sl on sl.schedule_id = s.id
       where sl.needs_replacement and sl.slot_date >= g.today
         and private.has_permission(g.id, me, 'SCHEDULE')
       group by g.id, g.name
      union all
      select 'swaps_to_approve', g.id, g.name, count(*), null::date, 4
        from mine g join public.swap_requests w on w.group_id = g.id
       where w.status = 'PENDING_SCHEDULER'
         and private.has_permission(g.id, me, 'SCHEDULE')
       group by g.id, g.name
      union all
      select 'swaps_for_me', g.id, g.name, count(*), null::date, 5
        from mine g join public.swap_requests w on w.group_id = g.id
       where w.status = 'PENDING_TARGET' and w.target_id = me
       group by g.id, g.name
      union all
      select 'drafts_soon', g.id, g.name, count(*), min(s.start_date), 6
        from mine g join public.schedules s on s.group_id = g.id
       where s.status = 'DRAFT' and s.kind = 'GROUP'
         and s.start_date <= g.today + 7 and s.end_date >= g.today
         and private.has_permission(g.id, me, 'SCHEDULE')
       group by g.id, g.name
      union all
      select 'tasks_reassign', g.id, g.name, count(*), min(o.occ_date), 7
        from mine g join public.task_occurrences o on o.group_id = g.id
       where o.needs_reassign and o.status = 'PENDING' and o.occ_date >= g.today
         and private.has_permission(g.id, me, 'MANAGE_TASKS')
       group by g.id, g.name
      union all
      select 'tasks_unaccepted', g.id, g.name, count(*), min(o.occ_date), 8
        from mine g join public.task_occurrences o on o.group_id = g.id
       where o.sent_at is not null and o.accepted_at is null and o.status = 'PENDING'
         and o.occ_date >= g.today and o.assignee_id is distinct from me
         and private.has_permission(g.id, me, 'MANAGE_TASKS')
       group by g.id, g.name
      union all
      select 'my_tasks_to_accept', g.id, g.name, count(*), min(o.occ_date), 9
        from mine g join public.task_occurrences o on o.group_id = g.id
       where o.assignee_id = me and o.accepted_at is null and o.status = 'PENDING'
         and o.occ_date >= g.today
       group by g.id, g.name
    ) x
   order by x.rank, x.group_name;
end;
$$;
