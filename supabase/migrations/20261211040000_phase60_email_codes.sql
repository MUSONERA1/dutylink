-- Phase 60: account codes by email, the phone number stays the identity.
--
-- Text messages cost credit on every code, so the codes that confirm a new account and reset a
-- password go by email (free, through the project's SMTP). An account is created with an email and a
-- password; once the email is confirmed, the person attaches their phone number here. From then on
-- they log in with the number and the password, and others find them by the number, as on WhatsApp.
--
-- The number is not proven by a code (that needs SMS); one number belongs to one account only.

create or replace function public.claim_my_phone(p_phone text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  v_e164 text := regexp_replace(coalesce(p_phone, ''), '[[:space:]()-]', '', 'g');
  v_digits text;
  v_phone text;
  v_confirmed timestamptz;
  v_meta jsonb;
  v_name text;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  if v_e164 !~ '^\+[1-9][0-9]{7,14}$' then
    raise exception 'invalid phone number' using errcode = '22023';
  end if;
  -- Supabase Auth keeps numbers without the "+".
  v_digits := substr(v_e164, 2);

  select u.phone, u.email_confirmed_at, coalesce(u.raw_user_meta_data, '{}'::jsonb)
    into v_phone, v_confirmed, v_meta
    from auth.users u
   where u.id = me
     for update;

  if coalesce(v_phone, '') <> '' then
    -- Asked again (a lost connection): the same number is fine, another one is not.
    if ltrim(v_phone, '+') = v_digits then
      return;
    end if;
    raise exception 'this account already has a phone number' using errcode = '22023';
  end if;
  if v_confirmed is null then
    raise exception 'confirm the email first' using errcode = '42501';
  end if;
  if exists (select 1 from auth.users u where u.phone in (v_digits, v_e164) and u.id <> me)
     or exists (select 1 from public.profiles p where p.phone_e164 = v_e164 and p.id <> me) then
    raise exception 'phone_taken' using errcode = '23505';
  end if;

  -- Confirmed, so the number and the password open the account.
  update auth.users
     set phone = v_digits,
         phone_confirmed_at = now()
   where id = me;

  -- The full names typed when the account was created.
  v_name := left(btrim(regexp_replace(coalesce(v_meta ->> 'full_name', ''), '[[:space:]]+', ' ', 'g')), 60);
  insert into public.profiles (id, phone_e164, phone_hash, display_name)
  values (me, v_e164, private.phone_hash(v_e164), v_name)
  on conflict (id) do update
    set phone_e164 = excluded.phone_e164,
        phone_hash = excluded.phone_hash,
        display_name = case
          when public.profiles.display_name = '' then excluded.display_name
          else public.profiles.display_name
        end;
end;
$$;

revoke all on function public.claim_my_phone(text) from public, anon;
grant execute on function public.claim_my_phone(text) to authenticated;
