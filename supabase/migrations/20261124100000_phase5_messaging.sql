-- Phase 5: messaging (group chat, direct chat, community announcements, joint coordination).
--
-- Messages live in Postgres; Supabase Realtime streams new rows to the phones that are allowed to see
-- them, because the row level security of `messages` is what Realtime applies. Membership is read live
-- (a removed member stops receiving at once). Sending goes through send_message, which is idempotent per
-- (sender, client id) so the phone's offline outbox can retry safely. Typing indicators use Realtime
-- broadcast and are not stored.
-- ===========================================================================

create table public.conversations (
  id              uuid primary key default gen_random_uuid(),
  type            text not null check (type in ('GROUP', 'DIRECT', 'ANNOUNCEMENTS', 'JOINT')),
  group_id        uuid references public.groups (id) on delete cascade,
  community_id    uuid references public.communities (id) on delete cascade,
  schedule_id     uuid references public.schedules (id) on delete cascade,
  direct_key      text unique,
  last_message_at timestamptz,
  created_at      timestamptz not null default now(),
  check (
    (type = 'GROUP' and group_id is not null) or
    (type = 'ANNOUNCEMENTS' and community_id is not null) or
    (type = 'JOINT' and schedule_id is not null) or
    (type = 'DIRECT' and direct_key is not null)
  )
);
create unique index conversations_group on public.conversations (group_id) where type = 'GROUP';
create unique index conversations_community on public.conversations (community_id) where type = 'ANNOUNCEMENTS';
create unique index conversations_schedule on public.conversations (schedule_id) where type = 'JOINT';

-- Only direct chats list their two people; the other kinds follow group or community membership.
create table public.conversation_members (
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  user_id         uuid not null references public.profiles (id) on delete cascade,
  primary key (conversation_id, user_id)
);
create index conversation_members_user on public.conversation_members (user_id);

-- Per person and chat: mute and where they stopped reading.
create table public.conversation_state (
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  user_id         uuid not null references public.profiles (id) on delete cascade,
  muted           boolean not null default false,
  last_read_at    timestamptz not null default 'epoch',
  primary key (conversation_id, user_id)
);

create table public.messages (
  id              uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  sender_id       uuid references public.profiles (id) on delete set null,
  -- Chosen by the phone; makes retries after a lost connection harmless.
  client_id       uuid,
  kind            text not null check (kind in ('TEXT', 'IMAGE', 'SYSTEM')),
  body            text not null default '' check (char_length(body) <= 4000),
  image_path      text,
  reply_to        uuid references public.messages (id) on delete set null,
  created_at      timestamptz not null default now(),
  unique (sender_id, client_id)
);
create index messages_conversation_time on public.messages (conversation_id, created_at desc);

create table public.message_receipts (
  message_id   uuid not null references public.messages (id) on delete cascade,
  user_id      uuid not null references public.profiles (id) on delete cascade,
  delivered_at timestamptz,
  read_at      timestamptz,
  primary key (message_id, user_id)
);

-- ---------------------------------------------------------------------------
-- Who may read and who may write
-- ---------------------------------------------------------------------------
create function private.can_read_conversation(p_conversation uuid, p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_user is not null and exists (
    select 1 from public.conversations c
     where c.id = p_conversation and (
       (c.type = 'GROUP' and private.is_member(c.group_id, p_user))
       or (c.type = 'ANNOUNCEMENTS' and private.is_community_member(c.community_id, p_user))
       or (c.type = 'DIRECT' and exists (
             select 1 from public.conversation_members m where m.conversation_id = c.id and m.user_id = p_user))
       or (c.type = 'JOINT' and cardinality(private.my_joint_groups(c.schedule_id, p_user)) > 0)
     )
  );
$$;

create function private.can_post_conversation(p_conversation uuid, p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.can_read_conversation(p_conversation, p_user) and exists (
    select 1 from public.conversations c
     where c.id = p_conversation and (
       (c.type = 'GROUP' and (
          not coalesce((select (g.settings ->> 'adminsOnlyChat')::boolean from public.groups g where g.id = c.group_id), false)
          or private.is_group_admin(c.group_id, p_user)
          or exists (select 1 from public.group_members m
                      where m.group_id = c.group_id and m.user_id = p_user and m.status = 'ACTIVE' and m.role_id is not null)))
       or (c.type = 'ANNOUNCEMENTS' and private.is_community_admin(c.community_id, p_user))
       or (c.type = 'DIRECT' and exists (
             select 1 from public.conversation_members o
              where o.conversation_id = c.id and o.user_id <> p_user and private.can_reach(p_user, o.user_id)))
       or c.type = 'JOINT'
     )
  );
$$;

create function private.me_can_read_conversation(p_conversation uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.can_read_conversation(p_conversation, (select auth.uid()));
$$;
grant execute on function private.me_can_read_conversation(uuid) to authenticated;

create function private.me_can_post_conversation(p_conversation uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.can_post_conversation(p_conversation, (select auth.uid()));
$$;
grant execute on function private.me_can_post_conversation(uuid) to authenticated;
revoke all on function private.can_read_conversation(uuid, uuid), private.can_post_conversation(uuid, uuid)
  from public, anon, authenticated;

alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.conversation_state enable row level security;
alter table public.messages enable row level security;
alter table public.message_receipts enable row level security;

create policy "conversations: who may read" on public.conversations for select to authenticated
  using (private.me_can_read_conversation(id));
create policy "conversation members: own" on public.conversation_members for select to authenticated
  using (user_id = (select auth.uid()));
create policy "conversation state: own" on public.conversation_state for select to authenticated
  using (user_id = (select auth.uid()));
create policy "messages: who may read the conversation" on public.messages for select to authenticated
  using (private.me_can_read_conversation(conversation_id));
create policy "receipts: mine, or for my own messages" on public.message_receipts for select to authenticated
  using (user_id = (select auth.uid())
         or exists (select 1 from public.messages m where m.id = message_id and m.sender_id = (select auth.uid())));

revoke all on public.conversations, public.conversation_members, public.conversation_state,
              public.messages, public.message_receipts from anon, authenticated;
grant select on public.conversations, public.conversation_members, public.conversation_state,
                public.messages, public.message_receipts to authenticated;

-- Phones listen to new messages and receipts (Realtime applies the policies above).
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.messages;
    alter publication supabase_realtime add table public.message_receipts;
  end if;
end
$$;

-- ---------------------------------------------------------------------------
-- Chat pictures: private bucket, <conversation id>/<user id>/<file>
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat-images', 'chat-images', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "chat-images: readers of the chat"
  on storage.objects for select to authenticated
  using (bucket_id = 'chat-images'
         and private.me_can_read_conversation(private.uuid_or_null((storage.foldername(name))[1])));

create policy "chat-images: writers upload their own"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'chat-images'
              and (storage.foldername(name))[2] = (select auth.uid())::text
              and private.me_can_post_conversation(private.uuid_or_null((storage.foldername(name))[1])));

-- ---------------------------------------------------------------------------
-- Finding or making the conversations
-- ---------------------------------------------------------------------------
create function private.ensure_group_conversation(p_group uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  cid uuid;
begin
  select id into cid from public.conversations where type = 'GROUP' and group_id = p_group;
  if cid is null then
    insert into public.conversations (type, group_id) values ('GROUP', p_group)
      on conflict (group_id) where type = 'GROUP' do nothing;
    select id into cid from public.conversations where type = 'GROUP' and group_id = p_group;
  end if;
  return cid;
end;
$$;

create function private.ensure_announcements_conversation(p_community uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  cid uuid;
begin
  select id into cid from public.conversations where type = 'ANNOUNCEMENTS' and community_id = p_community;
  if cid is null then
    insert into public.conversations (type, community_id) values ('ANNOUNCEMENTS', p_community)
      on conflict (community_id) where type = 'ANNOUNCEMENTS' do nothing;
    select id into cid from public.conversations where type = 'ANNOUNCEMENTS' and community_id = p_community;
  end if;
  return cid;
end;
$$;

revoke all on function private.ensure_group_conversation(uuid), private.ensure_announcements_conversation(uuid)
  from public, anon, authenticated;

create function public.get_group_conversation(p_group uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_member(p_group);
  return private.ensure_group_conversation(p_group);
end;
$$;

create function public.get_announcements_conversation(p_community uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not private.is_community_member(p_community, auth.uid()) then
    -- Outsiders cannot even tell that the community exists.
    raise exception 'not found' using errcode = 'PT404';
  end if;
  return private.ensure_announcements_conversation(p_community);
end;
$$;

create function public.get_direct_conversation(p_user uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  key text;
  cid uuid;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if p_user is null or p_user = me or not private.can_reach(me, p_user) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  key := least(me::text, p_user::text) || ':' || greatest(me::text, p_user::text);
  select id into cid from public.conversations where direct_key = key;
  if cid is null then
    insert into public.conversations (type, direct_key) values ('DIRECT', key)
      on conflict (direct_key) do nothing;
    select id into cid from public.conversations where direct_key = key;
    insert into public.conversation_members (conversation_id, user_id) values (cid, me), (cid, p_user)
      on conflict do nothing;
  end if;
  return cid;
end;
$$;

-- The chat of the schedulers of every group of a joint schedule.
create function public.get_joint_conversation(p_schedule uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  cid uuid;
begin
  if auth.uid() is null or cardinality(private.my_joint_groups(p_schedule, auth.uid())) = 0 then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select id into cid from public.conversations where type = 'JOINT' and schedule_id = p_schedule;
  if cid is null then
    insert into public.conversations (type, schedule_id) values ('JOINT', p_schedule)
      on conflict (schedule_id) where type = 'JOINT' do nothing;
    select id into cid from public.conversations where type = 'JOINT' and schedule_id = p_schedule;
  end if;
  return cid;
end;
$$;

-- ---------------------------------------------------------------------------
-- Sending
-- ---------------------------------------------------------------------------
create function private.add_system_message(p_conversation uuid, p_text text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.messages (conversation_id, sender_id, kind, body) values (p_conversation, null, 'SYSTEM', left(p_text, 4000));
  update public.conversations set last_message_at = now() where id = p_conversation;
end;
$$;
revoke all on function private.add_system_message(uuid, text) from public, anon, authenticated;

create function public.send_message(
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
  insert into public.messages (conversation_id, sender_id, client_id, kind, body, image_path, reply_to)
  values (p_conversation, me, p_client_id, case when p_image_path is null then 'TEXT' else 'IMAGE' end,
          body, p_image_path, p_reply_to)
  returning * into msg;
  update public.conversations set last_message_at = msg.created_at where id = p_conversation;
  -- The sender has obviously read it.
  insert into public.message_receipts (message_id, user_id, delivered_at, read_at) values (msg.id, me, msg.created_at, msg.created_at);
  return to_jsonb(msg);
end;
$$;

-- ---------------------------------------------------------------------------
-- Reading, ticks, unread counts, mute
-- ---------------------------------------------------------------------------
create function private.conversation_recipients(p_conversation uuid, p_sender uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select case c.type
    when 'GROUP' then (select count(*)::integer from public.group_members m
                        where m.group_id = c.group_id and m.status = 'ACTIVE' and m.user_id <> coalesce(p_sender, '00000000-0000-0000-0000-000000000000'))
    when 'DIRECT' then 1
    else 0
  end
  from public.conversations c where c.id = p_conversation;
$$;
revoke all on function private.conversation_recipients(uuid, uuid) from public, anon, authenticated;

create function public.list_messages(p_conversation uuid, p_before timestamptz default null, p_limit integer default 50)
returns table (
  id uuid, sender_id uuid, sender_name text, kind text, body text, image_path text,
  reply_to uuid, reply_body text, reply_sender_name text, client_id uuid, created_at timestamptz,
  recipients integer, delivered_count integer, read_count integer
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
           m.reply_to, r.body, rp.display_name, m.client_id, m.created_at,
           case when m.sender_id = me then private.conversation_recipients(p_conversation, m.sender_id) else 0 end,
           case when m.sender_id = me then (select count(*)::integer from public.message_receipts x
                                              where x.message_id = m.id and x.user_id <> me and x.delivered_at is not null) else 0 end,
           case when m.sender_id = me then (select count(*)::integer from public.message_receipts x
                                              where x.message_id = m.id and x.user_id <> me and x.read_at is not null) else 0 end
      from public.messages m
      left join public.profiles sp on sp.id = m.sender_id
      left join public.messages r on r.id = m.reply_to
      left join public.profiles rp on rp.id = r.sender_id
     where m.conversation_id = p_conversation and (p_before is null or m.created_at < p_before)
     order by m.created_at desc
     limit p_limit;
end;
$$;

create function public.mark_delivered(p_conversation uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  n integer;
begin
  if me is null or not private.can_read_conversation(p_conversation, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  insert into public.message_receipts (message_id, user_id, delivered_at)
  select m.id, me, now() from public.messages m
   where m.conversation_id = p_conversation and m.sender_id is distinct from me and m.kind <> 'SYSTEM'
     and not exists (select 1 from public.message_receipts r where r.message_id = m.id and r.user_id = me)
   order by m.created_at desc limit 500
  on conflict do nothing;
  get diagnostics n = row_count;
  return n;
end;
$$;

create function public.mark_read(p_conversation uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  n integer;
begin
  if me is null or not private.can_read_conversation(p_conversation, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  perform public.mark_delivered(p_conversation);
  update public.message_receipts r set read_at = now()
   from public.messages m
  where r.message_id = m.id and m.conversation_id = p_conversation and r.user_id = me and r.read_at is null;
  get diagnostics n = row_count;
  insert into public.conversation_state (conversation_id, user_id, last_read_at) values (p_conversation, me, now())
    on conflict (conversation_id, user_id) do update set last_read_at = excluded.last_read_at;
  return n;
end;
$$;

create function public.set_conversation_muted(p_conversation uuid, p_muted boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null or not private.can_read_conversation(p_conversation, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  insert into public.conversation_state (conversation_id, user_id, muted) values (p_conversation, me, coalesce(p_muted, false))
    on conflict (conversation_id, user_id) do update set muted = excluded.muted;
end;
$$;

-- The Chats tab: my group chats, my community announcements, my direct chats and joint chats.
create function public.list_my_conversations()
returns table (
  id uuid, type text, title text, group_id uuid, community_id uuid, schedule_id uuid, other_user_id uuid,
  photo_path text, last_body text, last_kind text, last_sender_name text, last_at timestamptz,
  unread integer, muted boolean, can_post boolean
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
               and u.created_at > coalesce(st.last_read_at, 'epoch')),
           coalesce(st.muted, false),
           private.can_post_conversation(c.id, me)
      from public.conversations c
      left join public.conversation_state st on st.conversation_id = c.id and st.user_id = me
      left join lateral (
        select m.body, m.kind, m.sender_id, m.created_at from public.messages m
         where m.conversation_id = c.id order by m.created_at desc limit 1
      ) lm on true
      left join public.profiles lp on lp.id = lm.sender_id
     where private.can_read_conversation(c.id, me)
     order by coalesce(lm.created_at, c.created_at) desc;
end;
$$;

-- ---------------------------------------------------------------------------
-- System messages from the rest of the app
-- ---------------------------------------------------------------------------
create function private.on_schedule_shared()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.kind = 'GROUP' and new.status = 'SHARED' and old.status is distinct from 'SHARED' then
    perform private.add_system_message(private.ensure_group_conversation(new.group_id),
      'Schedule "' || new.name || '" was shared (' || to_char(new.start_date, 'DD Mon') || ' - ' || to_char(new.end_date, 'DD Mon') || ').');
  end if;
  return null;
end;
$$;
create trigger schedules_shared_message after update of status on public.schedules
  for each row execute function private.on_schedule_shared();

create function private.on_joint_shared()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  nm text;
begin
  if new.shared_at is not null and old.shared_at is null then
    select name into nm from public.schedules where id = new.schedule_id;
    perform private.add_system_message(private.ensure_group_conversation(new.group_id),
      'Joint schedule "' || nm || '" was shared.');
  end if;
  return null;
end;
$$;
create trigger joint_shared_message after update of shared_at on public.joint_participants
  for each row execute function private.on_joint_shared();

create function private.on_member_joined()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  nm text;
begin
  if new.status = 'ACTIVE' and (tg_op = 'INSERT' or old.status is distinct from 'ACTIVE') then
    select display_name into nm from public.profiles where id = new.user_id;
    if coalesce(nm, '') <> '' then
      perform private.add_system_message(private.ensure_group_conversation(new.group_id), nm || ' joined');
    end if;
  end if;
  return null;
end;
$$;
create trigger members_joined_message after insert or update of status on public.group_members
  for each row execute function private.on_member_joined();

revoke all on function private.on_schedule_shared(), private.on_joint_shared(), private.on_member_joined()
  from public, anon, authenticated;

revoke all on function
  public.get_group_conversation(uuid), public.get_announcements_conversation(uuid),
  public.get_direct_conversation(uuid), public.get_joint_conversation(uuid),
  public.send_message(uuid, uuid, text, text, uuid), public.list_messages(uuid, timestamptz, integer),
  public.mark_delivered(uuid), public.mark_read(uuid), public.set_conversation_muted(uuid, boolean),
  public.list_my_conversations()
  from public, anon;
grant execute on function
  public.get_group_conversation(uuid), public.get_announcements_conversation(uuid),
  public.get_direct_conversation(uuid), public.get_joint_conversation(uuid),
  public.send_message(uuid, uuid, text, text, uuid), public.list_messages(uuid, timestamptz, integer),
  public.mark_delivered(uuid), public.mark_read(uuid), public.set_conversation_muted(uuid, boolean),
  public.list_my_conversations()
  to authenticated;
