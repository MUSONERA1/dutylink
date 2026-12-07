-- Owner request (2026-12-07): "be able to add members and see my contacts that are registered, as WhatsApp
-- does". The contact lookup now also says which of the numbers the phone sent belongs to each person found
-- (a number the person already has in their address book; nothing new is revealed), so the app shows the
-- name saved in the phone, lists the other contacts to invite, and can add a member by typing a number.
-- Same limits as before: numbers are hashed with the secret pepper, never stored, 5000 a call, 30 calls an hour.

drop function public.match_contacts(text[]);

create function public.match_contacts(phones text[])
returns table (phone text, id uuid, display_name text, photo_url text, about text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  hashes text[];
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if phones is null or coalesce(array_length(phones, 1), 0) = 0 then
    return;
  end if;
  if array_length(phones, 1) > 5000 then
    raise exception 'too many numbers in one request (max 5000)' using errcode = '54000';
  end if;

  delete from private.match_calls where called_at < now() - interval '1 day';
  if (select count(*) from private.match_calls
       where user_id = me and called_at > now() - interval '1 hour') >= 30 then
    raise exception 'too many contact lookups, try again later' using errcode = '54000';
  end if;
  insert into private.match_calls (user_id) values (me);

  select array_agg(distinct private.phone_hash(p))
    into hashes
    from unnest(phones) as p
   where p ~ '^\+[1-9][0-9]{6,14}$';

  if hashes is null then
    return;
  end if;

  return query
    with found as (
      -- Each person with the number the phone sent for them (a number the person already has), so
      -- the app can show the name saved in the phone, like WhatsApp.
      select distinct on (pr.id) i.phone, pr.id, pr.display_name, pr.photo_url, pr.about
        from public.profiles pr
        join (select distinct x as phone, private.phone_hash(x) as hash
                from unnest(phones) as x
               where x ~ '^\+[1-9][0-9]{6,14}$') i on i.hash = pr.phone_hash
       where pr.phone_hash = any (hashes)
         and pr.id <> me
         and pr.deleted_at is null
         and pr.display_name <> ''
         and not exists (
           select 1 from public.blocks b
            where (b.blocker_id = me and b.blocked_id = pr.id)
               or (b.blocker_id = pr.id and b.blocked_id = me)
         )
    ), remembered as (
      insert into private.discoveries (viewer_id, target_id)
      select me, f.id from found f
      on conflict (viewer_id, target_id) do update set seen_at = now()
      returning 1
    )
    select f.phone, f.id, f.display_name, f.photo_url, f.about from found f order by f.display_name;
end;
$$;
revoke all on function public.match_contacts(text[]) from public, anon;
grant execute on function public.match_contacts(text[]) to authenticated;
