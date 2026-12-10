-- Owner request (2026-12-10): "start using real phone numbers, as in real life, but free".
-- Supabase Auth hands every sign-in code to this function (the "Send SMS hook", available on the free plan,
-- turned on in the dashboard: Authentication > Hooks > Send SMS > Postgres > public.send_sms_via_gateway).
-- The function asks the SMSGate app (free, open source) on an Android phone with a SIM card, through the free
-- SMSGate cloud, to send the code as an ordinary SMS from that SIM. The only cost is the SIM's own SMS price.
-- The gateway's login lives in private.secrets ('sms_gateway_user', 'sms_gateway_password'; optional
-- 'sms_gateway_url' for a private gateway), set by hand on the server, never in the code. pg_net sends the request
-- in the background, so the hook answers well within the 2 seconds Supabase gives it. Changing to a paid SMS
-- provider later only means changing this function.

do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_net') then
    create extension if not exists pg_net;
  end if;
end;
$$;

create or replace function public.send_sms_via_gateway(event jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  phone text := btrim(coalesce(event -> 'user' ->> 'phone', ''));
  otp text := event -> 'sms' ->> 'otp';
  gw_user text := (select s.value from private.secrets s where s.name = 'sms_gateway_user');
  gw_pass text := (select s.value from private.secrets s where s.name = 'sms_gateway_password');
  gw_url text := coalesce((select s.value from private.secrets s where s.name = 'sms_gateway_url'),
                          'https://api.sms-gate.app/3rdparty/v1/messages');
begin
  if phone = '' or otp is null or otp !~ '^[0-9]{4,10}$' then
    return jsonb_build_object('error', jsonb_build_object(
      'http_code', 400, 'message', 'phone number or code missing'));
  end if;
  if gw_user is null or gw_pass is null then
    return jsonb_build_object('error', jsonb_build_object(
      'http_code', 500, 'message', 'the SMS gateway is not set up'));
  end if;
  -- Supabase may keep the number without its +.
  if left(phone, 1) <> '+' then
    phone := '+' || phone;
  end if;
  perform net.http_post(
    url := gw_url,
    body := jsonb_build_object(
      'textMessage', jsonb_build_object(
        'text', 'DutyLink: ' || otp || ' ni kode yawe / is your code. Ntuyihe undi. Do not share it.'),
      'phoneNumbers', jsonb_build_array(phone),
      'ttl', 600),
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Basic ' || replace(encode(convert_to(gw_user || ':' || gw_pass, 'UTF8'), 'base64'), E'\n', '')));
  return '{}'::jsonb;
end;
$$;
revoke all on function public.send_sms_via_gateway(jsonb) from public, anon, authenticated;

-- Only Supabase Auth calls it.
do $$
begin
  if exists (select 1 from pg_roles where rolname = 'supabase_auth_admin') then
    execute 'grant execute on function public.send_sms_via_gateway(jsonb) to supabase_auth_admin';
  end if;
end;
$$;
