-- Owner request (2026-12-08): end-to-end encryption of chats, as in WhatsApp.
--
-- Each phone makes its own X25519 key pair; the private key never leaves the phone, the public key is kept on
-- the profile. A message to a direct or group chat is locked on the sender's phone with a fresh key (AES-256-GCM),
-- and that key is locked for each person of the chat with a key agreed between the sender's private key and
-- that person's public key (X25519 + HKDF-SHA256). The server stores and forwards "e2e1." envelopes it cannot
-- read. The phones encrypt only when every person of the chat has a key, so nobody misses a message; system
-- lines and schedule cards written by the server stay readable, as in WhatsApp.

alter table public.profiles add column e2e_key text
  check (e2e_key is null or e2e_key ~ '^[A-Za-z0-9+/]{43}=$');

-- Encrypted messages are longer than their text.
alter table public.messages drop constraint messages_body_check;
alter table public.messages add constraint messages_body_check
  check (char_length(body) <= case when kind = 'CARD' then 60000
                                   when body like 'e2e1.%' then 120000
                                   else 4000 end);

-- A phone publishes its public key (32 bytes, base64).
create function public.set_my_e2e_key(p_key text)
returns void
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
  if p_key is null or p_key !~ '^[A-Za-z0-9+/]{43}=$' then
    raise exception 'not a public key' using errcode = '22023';
  end if;
  update public.profiles set e2e_key = p_key where id = me and deleted_at is null;
end;
$$;
revoke all on function public.set_my_e2e_key(text) from public, anon;
grant execute on function public.set_my_e2e_key(text) to authenticated;

-- The people of a direct or group chat and their public keys (null for who has none yet), for the phone that
-- encrypts. Other chats (announcements, joint coordination) are not encrypted: no rows.
create function public.conversation_keys(p_conversation uuid)
returns table (user_id uuid, e2e_key text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  c public.conversations;
begin
  select * into c from public.conversations where id = p_conversation;
  if me is null or not found or not private.can_read_conversation(p_conversation, me) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  if c.type = 'DIRECT' then
    return query
      select p.id, p.e2e_key
        from public.conversation_members o join public.profiles p on p.id = o.user_id
       where o.conversation_id = p_conversation and p.deleted_at is null
       order by p.id;
  elsif c.type = 'GROUP' then
    return query
      select p.id, p.e2e_key
        from public.group_members m join public.profiles p on p.id = m.user_id
       where m.group_id = c.group_id and m.status = 'ACTIVE' and p.deleted_at is null
       order by p.id;
  end if;
end;
$$;
revoke all on function public.conversation_keys(uuid) from public, anon;
grant execute on function public.conversation_keys(uuid) to authenticated;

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
  -- An end-to-end encrypted message carries the text locked once and its key locked for each person
  -- of the chat, so it is longer than the text; the server cannot read it.
  if char_length(body) > (case when body like 'e2e1.%' then 120000 else 4000 end) then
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
