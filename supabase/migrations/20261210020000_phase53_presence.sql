-- Owner request (2026-12-10): "in chats, see if the user is online, typing, last seen, and options to disable
-- them as WhatsApp does". So:
-- - while DutyLink is open the phone says so every 30 seconds (set_online(true)); when it goes to the background
--   it says so too (set_online(false)). Somebody is "online" for 70 seconds after the last sign; "last seen" is
--   the time of the last sign;
-- - in a direct chat the other person's line shows "online", or "last seen today at 14:05", or nothing, as their
--   choices allow: who sees my last seen (everyone, my contacts, nobody) and who sees when I am online (everyone,
--   same as last seen). As in WhatsApp, whoever does not share their own last seen (or online) with somebody does
--   not see theirs either. People who blocked each other see nothing;
-- - "typing…" can be turned off (the phone then does not send it); the choice is kept here so it follows the
--   person to every phone;
-- - "my contacts" are the people whose number I have in my address book and who were found on DutyLink with it
--   (private.discoveries).
-- Everything lives in a private table that only these functions read: nobody can query the times directly.

create table private.presence (
  user_id      uuid primary key references public.profiles (id) on delete cascade,
  last_seen_at timestamptz,
  online_until timestamptz,
  last_seen_to text not null default 'EVERYONE' check (last_seen_to in ('EVERYONE', 'CONTACTS', 'NOBODY')),
  online_to    text not null default 'EVERYONE' check (online_to in ('EVERYONE', 'SAME_AS_LAST_SEEN')),
  shows_typing boolean not null default true
);
revoke all on private.presence from public, anon, authenticated;

-- The phone is open (p_online) or went to the background.
create function public.set_online(p_online boolean)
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
  insert into private.presence (user_id, last_seen_at, online_until)
  values (me, now(), case when coalesce(p_online, false) then now() + interval '70 seconds' end)
  on conflict (user_id) do update
    set last_seen_at = now(), online_until = excluded.online_until;
end;
$$;
revoke all on function public.set_online(boolean) from public, anon;
grant execute on function public.set_online(boolean) to authenticated;

create function public.my_presence_settings()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  p private.presence;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  select * into p from private.presence where user_id = me;
  return jsonb_build_object(
    'last_seen', coalesce(p.last_seen_to, 'EVERYONE'),
    'online', coalesce(p.online_to, 'EVERYONE'),
    'typing', coalesce(p.shows_typing, true));
end;
$$;
revoke all on function public.my_presence_settings() from public, anon;
grant execute on function public.my_presence_settings() to authenticated;

create function public.set_presence_settings(p_last_seen text, p_online text, p_typing boolean)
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
  if p_last_seen is null or p_last_seen not in ('EVERYONE', 'CONTACTS', 'NOBODY') then
    raise exception 'last seen must be EVERYONE, CONTACTS or NOBODY' using errcode = '22023';
  end if;
  if p_online is null or p_online not in ('EVERYONE', 'SAME_AS_LAST_SEEN') then
    raise exception 'online must be EVERYONE or SAME_AS_LAST_SEEN' using errcode = '22023';
  end if;
  insert into private.presence (user_id, last_seen_to, online_to, shows_typing)
  values (me, p_last_seen, p_online, coalesce(p_typing, true))
  on conflict (user_id) do update
    set last_seen_to = excluded.last_seen_to, online_to = excluded.online_to,
        shows_typing = excluded.shows_typing;
end;
$$;
revoke all on function public.set_presence_settings(text, text, boolean) from public, anon;
grant execute on function public.set_presence_settings(text, text, boolean) to authenticated;

-- Whether p_owner shows their last seen to p_viewer (no row yet: the defaults, everyone).
create function private.shows_last_seen(p_owner uuid, p_viewer uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case coalesce((select p.last_seen_to from private.presence p where p.user_id = p_owner), 'EVERYONE')
           when 'EVERYONE' then true
           when 'CONTACTS' then exists (
             select 1 from private.discoveries d where d.viewer_id = p_owner and d.target_id = p_viewer)
           else false
         end;
$$;

create function private.shows_online(p_owner uuid, p_viewer uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case coalesce((select p.online_to from private.presence p where p.user_id = p_owner), 'EVERYONE')
           when 'EVERYONE' then true
           else private.shows_last_seen(p_owner, p_viewer)
         end;
$$;
revoke all on function private.shows_last_seen(uuid, uuid), private.shows_online(uuid, uuid)
  from public, anon, authenticated;

-- What I may see of the other person of a direct chat: online now, and when they were last seen.
create function public.chat_presence(p_conversation uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  other uuid;
  p private.presence;
  see_last boolean;
  see_online boolean;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if not exists (
    select 1 from public.conversations c
      join public.conversation_members m on m.conversation_id = c.id and m.user_id = me
     where c.id = p_conversation and c.type = 'DIRECT'
  ) then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  select m.user_id into other from public.conversation_members m
   where m.conversation_id = p_conversation and m.user_id <> me
   limit 1;
  if other is null or exists (
    select 1 from public.blocks b
     where (b.blocker_id = me and b.blocked_id = other) or (b.blocker_id = other and b.blocked_id = me)
  ) then
    return jsonb_build_object('online', false, 'last_seen_at', null);
  end if;
  select * into p from private.presence where user_id = other;
  -- Both ways, as in WhatsApp: you see it only when you also show yours to them.
  see_last := private.shows_last_seen(other, me) and private.shows_last_seen(me, other);
  see_online := private.shows_online(other, me) and private.shows_online(me, other);
  return jsonb_build_object(
    'online', see_online and coalesce(p.online_until > now(), false),
    'last_seen_at', case when see_last then p.last_seen_at end);
end;
$$;
revoke all on function public.chat_presence(uuid) from public, anon;
grant execute on function public.chat_presence(uuid) to authenticated;
