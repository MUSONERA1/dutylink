-- Owner request (2026-12-07): "remove those features of creating tables and improve the way duty, post and
-- task features work". Tables (phases 37, 39, 40: tables, their sheets and data lists, and the right to make
-- them) are removed; scheduling is done with duties, posts, shifts and tasks. Kinds of request (phase 37)
-- stay. Tables already shared in a group chat stay readable: their card holds its own text.

-- Notifications pointing to sheets that no longer exist.
delete from public.notifications where type = 'roster_shared';

-- Rights: the admin holds every responsibility again, members what their role gives (no more grants).
create or replace function private.permissions_of(gid uuid, uid uuid)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when private.is_group_admin(gid, uid) then private.all_permissions()
    else coalesce((
      select r.permissions
        from public.group_members m
        join public.roles r on r.id = m.role_id and r.group_id = m.group_id
       where m.group_id = gid and m.user_id = uid and m.status = 'ACTIVE'
    ), '{}'::text[])
  end;
$$;

drop function public.grant_permission(uuid, uuid, text, boolean);
drop function public.list_member_grants(uuid);
drop table public.member_grants;

-- Tables, their sheets and their data.
drop function public.create_roster(uuid, text, jsonb, uuid[]);
drop function public.update_roster(uuid, text, jsonb, uuid[]);
drop function public.delete_roster(uuid);
drop function public.list_rosters(uuid);
drop function public.list_roster_sheets(uuid);
drop function public.get_roster_sheet(uuid, date);
drop function public.save_roster_sheet(uuid, date, jsonb);
drop function public.auto_fill_roster_sheet(uuid, date);
drop function public.copy_roster_sheet(uuid, date, date);
drop function public.share_roster_sheet(uuid, date, boolean, boolean);
drop function public.list_roster_lists(uuid);
drop function public.save_roster_list(uuid, uuid, text, text[]);
drop function public.delete_roster_list(uuid);

drop function private.check_layout(jsonb, uuid);
drop function private.layout_spans(jsonb);
drop function private.layout_row_dates(jsonb, date);
drop function private.cell_text(jsonb, jsonb, date);
drop function private.layout_from_old(text, smallint[], text[], integer, text[], jsonb);
drop function private.cells_from_old(text, smallint[], integer, text[], date, jsonb);
drop function private.sheet_period(jsonb, date);
drop function private.monday_of(date);

drop table public.roster_sheets;
drop table public.rosters;
drop table public.roster_lists;
