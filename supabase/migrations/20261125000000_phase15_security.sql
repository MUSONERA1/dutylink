-- Phase 15 security review: the helpers in the private schema are not reachable through the
-- API (only `public` is exposed), but they were still executable by anyone who could connect
-- as `anon` because new functions are granted to PUBLIC by default. Close that as defence in
-- depth: nobody but the owner and the service role can call them directly; the functions the
-- policies need are granted one by one (the me_* wrappers) and keep working.

revoke execute on all functions in schema private from public;
revoke execute on all functions in schema private from anon;
grant execute on all functions in schema private to service_role;

-- Functions added by later migrations follow the same rule.
alter default privileges in schema private revoke execute on functions from public;
alter default privileges in schema private revoke execute on functions from anon;
alter default privileges in schema private grant execute on functions to service_role;
