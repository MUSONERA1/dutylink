-- Owner requests: user names, phone numbers visible to the members of a group, deleting a sent
-- message, and seeing who read a sent message.

-- ---------------------------------------------------------------------------
-- User names: a short @name each person can choose; shown with the name in the chat.
-- ---------------------------------------------------------------------------
alter table public.profiles add column username text;
alter table public.profiles
  add constraint profiles_username_format check (username is null or username ~ '^[a-z0-9_.]{3,24}$');
create unique index profiles_username_unique on public.profiles (lower(username)) where username is not null;

create function public.set_username(p_username text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  name text := nullif(lower(btrim(coalesce(p_username, ''))), '');
begin
  if me is null then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if name is not null and name !~ '^[a-z0-9_.]{3,24}$' then
    raise exception 'a user name has 3 to 24 letters, digits, dots or underscores' using errcode = '22023';
  end if;
  if name is not null and exists (select 1 from public.profiles where lower(username) = name and id <> me) then
    raise exception 'that user name is taken' using errcode = 'P0001';
  end if;
  update public.profiles set username = name where id = me;
end;
$$;
revoke all on function public.set_username(text) from public, anon;
grant execute on function public.set_username(text) to authenticated;

-- ---------------------------------------------------------------------------
-- One member's profile: the phone number now shows to everybody in the group.
-- ---------------------------------------------------------------------------
create or replace function public.get_member_profile(p_group uuid, p_user uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  manager boolean;
  m public.group_members;
  g public.groups;
  p public.profiles;
  r public.roles;
begin
  perform private.require_member(p_group);
  manager := private.me_has_permission(p_group, 'MANAGE_MEMBERS');
  select * into m from public.group_members
   where group_id = p_group and user_id = p_user
     and (status = 'ACTIVE' or (manager and status = 'DISABLED'));
  if m.id is null then
    raise exception 'not found' using errcode = 'PT404';
  end if;
  select * into g from public.groups where id = p_group;
  select * into p from public.profiles where id = p_user;
  select * into r from public.roles where id = m.role_id;
  return jsonb_build_object(
    'user_id', p.id,
    'display_name', p.display_name,
    'username', p.username,
    'photo_url', p.photo_url,
    'about', p.about,
    'phone', p.phone_e164,
    'role_name', r.name,
    'rank_title', m.rank_title,
    'qualification_tags', m.qualification_tags,
    'is_admin', g.admin_user_id = p_user,
    'status', m.status,
    'schedulable', m.schedulable,
    'joined_at', m.joined_at
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Messages: a sender can delete a message (it stays as "deleted" so replies still make sense).
-- ---------------------------------------------------------------------------
alter table public.messages add column deleted_at timestamptz;

create function public.delete_message(p_message uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  m public.messages;
begin
  select * into m from public.messages where id = p_message;
  if m.id is null or m.sender_id is distinct from me then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  update public.messages
     set deleted_at = coalesce(deleted_at, now()), body = '', image_path = null
   where id = p_message;
end;
$$;
revoke all on function public.delete_message(uuid) from public, anon;
grant execute on function public.delete_message(uuid) to authenticated;

-- Who has received and read a message: only for the person who sent it.
create function public.message_readers(p_message uuid)
returns table (
  user_id uuid, display_name text, username text, photo_url text,
  delivered_at timestamptz, read_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  m public.messages;
begin
  select * into m from public.messages where id = p_message;
  if m.id is null or m.sender_id is distinct from me then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  return query
    select x.user_id, p.display_name, p.username, p.photo_url, x.delivered_at, x.read_at
      from public.message_receipts x
      join public.profiles p on p.id = x.user_id
     where x.message_id = p_message and x.user_id <> me
     order by x.read_at nulls last, p.display_name;
end;
$$;
revoke all on function public.message_readers(uuid) from public, anon;
grant execute on function public.message_readers(uuid) to authenticated;

-- The message list now tells the sender's user name, and which messages were deleted.
drop function public.list_messages(uuid, timestamptz, integer);
create function public.list_messages(p_conversation uuid, p_before timestamptz default null, p_limit integer default 50)
returns table (
  id uuid, sender_id uuid, sender_name text, kind text, body text, image_path text,
  reply_to uuid, reply_body text, reply_sender_name text, client_id uuid, created_at timestamptz,
  recipients integer, delivered_count integer, read_count integer,
  sender_username text, reply_sender_username text, deleted_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null or not private.can_read_conversation(p_conversation, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_limit is null or p_limit < 1 or p_limit > 200 then
    raise exception 'ask for 1 to 200 messages' using errcode = '22023';
  end if;
  return query
    select m.id, m.sender_id, sp.display_name, m.kind, m.body, m.image_path,
           m.reply_to, case when r.deleted_at is null then r.body else '' end, rp.display_name, m.client_id, m.created_at,
           case when m.sender_id = me then private.conversation_recipients(p_conversation, m.sender_id) else 0 end,
           case when m.sender_id = me then (select count(*)::integer from public.message_receipts x
                                              where x.message_id = m.id and x.user_id <> me and x.delivered_at is not null) else 0 end,
           case when m.sender_id = me then (select count(*)::integer from public.message_receipts x
                                              where x.message_id = m.id and x.user_id <> me and x.read_at is not null) else 0 end,
           sp.username, rp.username, m.deleted_at
      from public.messages m
      left join public.profiles sp on sp.id = m.sender_id
      left join public.messages r on r.id = m.reply_to
      left join public.profiles rp on rp.id = r.sender_id
     where m.conversation_id = p_conversation and (p_before is null or m.created_at < p_before)
     order by m.created_at desc
     limit p_limit;
end;
$$;
revoke all on function public.list_messages(uuid, timestamptz, integer) from public, anon;
grant execute on function public.list_messages(uuid, timestamptz, integer) to authenticated;
