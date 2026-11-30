-- Redesign, phase 1: one place that answers "what needs me?". Every decision or answer that waits for
-- the signed-in person, across all their groups, each counted once per group. A leader only sees the
-- kinds their responsibilities allow; everybody sees what waits for their own answer. Nothing here is
-- new data: it gathers what the separate screens already show, so nobody has to open each one to find
-- out.

create function public.my_attention()
returns table (kind text, group_id uuid, group_name text, item_count integer, first_date date)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;
  return query
  with mine as (
    select g.id, g.name, g.timezone, (now() at time zone g.timezone)::date as today
      from public.groups g
      join public.group_members m on m.group_id = g.id and m.user_id = me and m.status = 'ACTIVE'
  )
  select x.kind, x.group_id, x.group_name, x.n::integer, x.first_date
    from (
      -- people asking to join the group
      select 'join_requests' as kind, g.id as group_id, g.name as group_name, count(*) as n,
             null::date as first_date, 1 as rank
        from mine g join public.invitations i on i.group_id = g.id
       where i.type = 'LINK_REQUEST' and i.status = 'PENDING' and i.expires_at > now()
         and private.has_permission(g.id, me, 'MANAGE_MEMBERS')
       group by g.id, g.name
      union all
      -- sick and break requests to decide (never one's own) and "I am back" to confirm
      select 'availability_requests', g.id, g.name, count(*), min(r.starts_on), 2
        from mine g join public.availability_requests r on r.group_id = g.id
       where r.user_id <> me
         and (r.status = 'PENDING' or (r.status = 'APPROVED' and r.back_requested_at is not null))
         and private.has_permission(g.id, me, 'HANDLE_REQUESTS')
       group by g.id, g.name
      union all
      -- places of a shared schedule that need a replacement (somebody became unavailable)
      select 'open_places', g.id, g.name, count(*), min(sl.slot_date), 3
        from mine g
        join public.schedules s on s.group_id = g.id and s.status = 'SHARED'
        join public.schedule_slots sl on sl.schedule_id = s.id
       where sl.needs_replacement and sl.slot_date >= g.today
         and private.has_permission(g.id, me, 'SCHEDULE')
       group by g.id, g.name
      union all
      -- swaps two colleagues agreed on, waiting for the scheduler
      select 'swaps_to_approve', g.id, g.name, count(*), null::date, 4
        from mine g join public.swap_requests w on w.group_id = g.id
       where w.status = 'PENDING_SCHEDULER'
         and private.has_permission(g.id, me, 'SCHEDULE')
       group by g.id, g.name
      union all
      -- a colleague asks me to take or exchange a duty
      select 'swaps_for_me', g.id, g.name, count(*), null::date, 5
        from mine g join public.swap_requests w on w.group_id = g.id
       where w.status = 'PENDING_TARGET' and w.target_id = me
       group by g.id, g.name
      union all
      -- drafts that start within a week and are not shared yet
      select 'drafts_soon', g.id, g.name, count(*), min(s.start_date), 6
        from mine g join public.schedules s on s.group_id = g.id
       where s.status = 'DRAFT' and s.kind = 'GROUP'
         and s.start_date <= g.today + 7 and s.end_date >= g.today
         and private.has_permission(g.id, me, 'SCHEDULE')
       group by g.id, g.name
      union all
      -- task days whose person cannot do them any more
      select 'tasks_reassign', g.id, g.name, count(*), min(o.occ_date), 7
        from mine g join public.task_occurrences o on o.group_id = g.id
       where o.needs_reassign and o.status = 'PENDING' and o.occ_date >= g.today
         and private.has_permission(g.id, me, 'MANAGE_TASKS')
       group by g.id, g.name
      union all
      -- task days that were sent but not accepted yet
      select 'tasks_unaccepted', g.id, g.name, count(*), min(o.occ_date), 8
        from mine g join public.task_occurrences o on o.group_id = g.id
       where o.sent_at is not null and o.accepted_at is null and o.status = 'PENDING'
         and o.occ_date >= g.today and o.assignee_id is distinct from me
         and private.has_permission(g.id, me, 'MANAGE_TASKS')
       group by g.id, g.name
      union all
      -- days of a task given to me that I have not answered
      select 'my_tasks_to_accept', g.id, g.name, count(*), min(o.occ_date), 9
        from mine g join public.task_occurrences o on o.group_id = g.id
       where o.assignee_id = me and o.accepted_at is null and o.status = 'PENDING'
         and o.occ_date >= g.today
       group by g.id, g.name
    ) x
   order by x.rank, x.group_name;
end;
$$;
revoke all on function public.my_attention() from public, anon;
grant execute on function public.my_attention() to authenticated;
