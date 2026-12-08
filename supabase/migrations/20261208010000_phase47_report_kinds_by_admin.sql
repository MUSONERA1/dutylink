-- Owner request (2026-12-08): "the group admin is the one who creates the things members can report (sick,
-- break, etc.); not every group must have sick and break; the admin or selected members confirm". So:
-- - a new group starts with no kind of report; the admin adds the kinds the group needs (the app offers Sick,
--   Break, Leave, Training and Day off as one-tap starts);
-- - only the group admin adds, changes or deletes kinds (no longer every holder of the group settings right);
-- - who confirms stays as it was: the admin always, the people chosen for the kind, or, when none are chosen,
--   the leaders who handle requests. Groups that already have Sick and Break keep them; the admin may delete
--   them. Requests made with a deleted kind keep their history.

create or replace function public.list_request_types(p_group uuid)
returns table (
  id uuid, name text, kind text, makes_unavailable boolean, active boolean, sort_order integer, approvers jsonb
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.require_member(p_group);
  return query
    select t.id, t.name, t.kind, t.makes_unavailable, t.active, t.sort_order,
           coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'name', p.display_name) order by p.display_name)
                       from public.request_type_approvers a join public.profiles p on p.id = a.user_id
                      where a.type_id = t.id), '[]'::jsonb)
      from public.request_types t
     where t.group_id = p_group
     order by t.sort_order, t.name;
end;
$$;

-- The admin adds a kind (p_type null) or changes one, with the people who confirm it.
create or replace function public.save_request_type(
  p_group uuid, p_type uuid, p_name text, p_makes_unavailable boolean, p_approvers uuid[], p_active boolean default true
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.require_admin(p_group);
  tid uuid := p_type;
  u uuid;
begin
  if p_name is null or char_length(btrim(p_name)) not between 1 and 40 then
    raise exception 'the name must be 1 to 40 characters' using errcode = '22023';
  end if;
  if cardinality(coalesce(p_approvers, '{}')) > 20 then
    raise exception 'choose at most 20 people to confirm' using errcode = '22023';
  end if;
  foreach u in array coalesce(p_approvers, '{}') loop
    if not exists (select 1 from public.group_members m where m.group_id = p_group and m.user_id = u and m.status = 'ACTIVE') then
      raise exception 'every person who confirms must be an active member of the group' using errcode = '22023';
    end if;
  end loop;
  if exists (select 1 from public.request_types t where t.group_id = p_group
              and lower(btrim(t.name)) = lower(btrim(p_name)) and t.id is distinct from tid) then
    raise exception 'there is already a kind of request with this name' using errcode = 'P0001';
  end if;
  if tid is null then
    insert into public.request_types (group_id, name, makes_unavailable, active, sort_order)
    values (p_group, btrim(p_name), coalesce(p_makes_unavailable, true), coalesce(p_active, true),
            (select coalesce(max(sort_order), 0) + 1 from public.request_types where group_id = p_group))
    returning id into tid;
  else
    update public.request_types
       set name = btrim(p_name), makes_unavailable = coalesce(p_makes_unavailable, true),
           active = coalesce(p_active, true)
     where id = tid and group_id = p_group;
    if not found then
      raise exception 'forbidden' using errcode = '42501';
    end if;
  end if;
  delete from public.request_type_approvers where type_id = tid;
  insert into public.request_type_approvers (type_id, user_id)
  select tid, x from (select distinct unnest(coalesce(p_approvers, '{}')) as x) d;
  perform private.write_audit(p_group, me, 'request_type.saved', 'request_type', tid, null,
    jsonb_build_object('name', btrim(p_name), 'approvers', cardinality(coalesce(p_approvers, '{}'))));
  return tid;
end;
$$;

drop function private.ensure_request_types(uuid);

create function public.delete_request_type(p_type uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.request_types;
  me uuid;
begin
  select * into t from public.request_types where id = p_type;
  if not found then
    raise exception 'forbidden' using errcode = '42501';
  end if;
  me := private.require_admin(t.group_id);
  delete from public.request_types where id = p_type;
  perform private.write_audit(t.group_id, me, 'request_type.deleted', 'request_type', p_type, null,
    jsonb_build_object('name', t.name));
end;
$$;
revoke all on function public.delete_request_type(uuid) from public, anon;
grant execute on function public.delete_request_type(uuid) to authenticated;
