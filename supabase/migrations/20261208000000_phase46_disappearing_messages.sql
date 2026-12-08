-- Owner request (2026-12-08): "security in chats: end-to-end encryption, locking the app, locking chats, and
-- disappearing messages, as in WhatsApp". This migration adds disappearing messages; locking the app and
-- chats happens on the phone, and end-to-end encryption follows in its own migration.
--
-- Disappearing messages: a chat can keep new messages 24 hours, 7 days or 90 days. Either person of a direct
-- chat may set it; in a group chat the people who manage the group's settings. A message gets its end when it
-- is sent; from then on nobody sees it (lists, the chat list, unread counts and Realtime all skip it) and a job
-- deletes it for good every five minutes. Messages sent before the setting keep living.

alter table public.conversations add column disappear_seconds integer
  check (disappear_seconds in (86400, 604800, 7776000));
alter table public.messages add column expires_at timestamptz;
create index messages_expiring on public.messages (expires_at) where expires_at is not null;

-- Realtime and direct reads follow the same rule as the lists.
drop policy "messages: who may read the conversation" on public.messages;
create policy "messages: who may read the conversation" on public.messages for select to authenticated
  using (private.me_can_read_conversation(conversation_id) and (expires_at is null or expires_at > now()));

create function public.set_disappearing(p_conversation uuid, p_seconds integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  c public.conversations;
  who text;
  what text;
begin
  select * into c from public.conversations where id = p_conversation;
  if me is null or not found or not private.can_read_conversation(p_conversation, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if p_seconds is not null and p_seconds not in (86400, 604800, 7776000) then
    raise exception 'disappearing messages last 24 hours, 7 days or 90 days' using errcode = '22023';
  end if;
  if c.type = 'GROUP' then
    perform private.require_permission(c.group_id, 'MANAGE_GROUP_SETTINGS');
  elsif c.type <> 'DIRECT' then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if c.disappear_seconds is not distinct from p_seconds then
    return;
  end if;
  update public.conversations set disappear_seconds = p_seconds where id = p_conversation;
  select display_name into who from public.profiles where id = me;
  what := case p_seconds when 86400 then '24 hours' when 604800 then '7 days' when 7776000 then '90 days' end;
  perform private.add_system_message(p_conversation,
    case when p_seconds is null
      then coalesce(who, 'Someone') || ' turned off disappearing messages.'
      else coalesce(who, 'Someone') || ' turned on disappearing messages: new messages disappear after ' || what || '.'
    end);
end;
$$;
revoke all on function public.set_disappearing(uuid, integer) from public, anon;
grant execute on function public.set_disappearing(uuid, integer) to authenticated;

create function private.delete_expired_messages()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.messages where expires_at <= now();
$$;
revoke all on function private.delete_expired_messages() from public, anon, authenticated;

do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('delete-expired-messages', '*/5 * * * *', 'select private.delete_expired_messages()');
  end if;
end;
$$;

create or replace function public.send_message(
  p_conversation uuid, p_client_id uuid, p_body text,
  p_image_path text default null, p_reply_to uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  msg public.messages;
  body text := btrim(coalesce(p_body, ''));
  g public.groups;
  c public.conversations;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if p_client_id is null then
    raise exception 'a message needs a client id' using errcode = '22023';
  end if;
  select * into c from public.conversations where id = p_conversation;
  if not found or not private.can_read_conversation(p_conversation, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  -- Idempotent: a retry of the same message returns the stored one.
  select * into msg from public.messages where sender_id = me and client_id = p_client_id;
  if found then
    return to_jsonb(msg);
  end if;
  if not private.can_post_conversation(p_conversation, me) then
    raise exception 'forbidden: you cannot write in this chat' using errcode = '42501';
  end if;
  if p_image_path is null and body = '' then
    raise exception 'write something first' using errcode = '22023';
  end if;
  if char_length(body) > 4000 then
    raise exception 'the message is too long (4000 characters)' using errcode = '22023';
  end if;
  if p_image_path is not null and p_image_path not like p_conversation::text || '/' || me::text || '/%' then
    raise exception 'the picture must be uploaded by you to this chat' using errcode = '22023';
  end if;
  if p_reply_to is not null and not exists (
    select 1 from public.messages r where r.id = p_reply_to and r.conversation_id = p_conversation
  ) then
    raise exception 'the message you reply to is not in this chat' using errcode = '22023';
  end if;
  insert into public.messages (conversation_id, sender_id, client_id, kind, body, image_path, reply_to, expires_at)
  values (p_conversation, me, p_client_id, case when p_image_path is null then 'TEXT' else 'IMAGE' end,
          body, p_image_path, p_reply_to,
          case when c.disappear_seconds is not null then now() + make_interval(secs => c.disappear_seconds) end)
  returning * into msg;
  update public.conversations set last_message_at = msg.created_at where id = p_conversation;
  -- The sender has obviously read it.
  insert into public.message_receipts (message_id, user_id, delivered_at, read_at) values (msg.id, me, msg.created_at, msg.created_at);
  return to_jsonb(msg);
end;
$$;

create or replace function public.list_messages(p_conversation uuid, p_before timestamptz default null, p_limit integer default 50)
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
       and (m.expires_at is null or m.expires_at > now())
     order by m.created_at desc
     limit p_limit;
end;
$$;

drop function public.list_my_conversations();
create function public.list_my_conversations()
returns table (
  id uuid, type text, title text, group_id uuid, community_id uuid, schedule_id uuid, other_user_id uuid,
  photo_path text, last_body text, last_kind text, last_sender_name text, last_at timestamptz,
  unread integer, muted boolean, can_post boolean, disappear_seconds integer
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  -- Every group and community I belong to has its chat from the first look.
  perform private.ensure_group_conversation(m.group_id)
    from public.group_members m where m.user_id = me and m.status = 'ACTIVE';
  perform private.ensure_announcements_conversation(c.id)
    from public.communities c where private.is_community_member(c.id, me);
  return query
    select c.id, c.type,
           case c.type
             when 'GROUP' then (select g.name from public.groups g where g.id = c.group_id)
             when 'ANNOUNCEMENTS' then (select x.name from public.communities x where x.id = c.community_id)
             when 'JOINT' then (select s.name from public.schedules s where s.id = c.schedule_id)
             else (select p.display_name from public.conversation_members o join public.profiles p on p.id = o.user_id
                    where o.conversation_id = c.id and o.user_id <> me limit 1)
           end,
           c.group_id, c.community_id, c.schedule_id,
           (select o.user_id from public.conversation_members o where o.conversation_id = c.id and o.user_id <> me and c.type = 'DIRECT' limit 1),
           case c.type when 'GROUP' then (select g.photo_url from public.groups g where g.id = c.group_id) end,
           lm.body, lm.kind, lp.display_name, lm.created_at,
           (select count(*)::integer from public.messages u
             where u.conversation_id = c.id and u.sender_id is distinct from me
               and u.created_at > coalesce(st.last_read_at, 'epoch')
               and (u.expires_at is null or u.expires_at > now())),
           coalesce(st.muted, false),
           private.can_post_conversation(c.id, me),
           c.disappear_seconds
      from public.conversations c
      left join public.conversation_state st on st.conversation_id = c.id and st.user_id = me
      left join lateral (
        select m.body, m.kind, m.sender_id, m.created_at from public.messages m
         where m.conversation_id = c.id and (m.expires_at is null or m.expires_at > now())
         order by m.created_at desc limit 1
      ) lm on true
      left join public.profiles lp on lp.id = lm.sender_id
     where private.can_read_conversation(c.id, me)
     order by coalesce(lm.created_at, c.created_at) desc;
end;
$$;


revoke all on function public.list_my_conversations() from public, anon;
grant execute on function public.list_my_conversations() to authenticated;
