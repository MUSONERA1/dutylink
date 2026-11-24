-- Trigger helper functions are never meant to be called through the API.
-- (Triggers keep working: EXECUTE is checked when a trigger is created, not when it fires.)
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.set_updated_at() from public, anon, authenticated;
