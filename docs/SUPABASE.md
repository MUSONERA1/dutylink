# DutyLink on Supabase

The backend is **Supabase only** (decision by the project owner, replacing the NestJS/Prisma/Redis/MinIO/Docker
design in the original spec). This file says how each spec feature is built. When a phase prompt in
[PHASES.md](PHASES.md) mentions "endpoint", "controller", "BullMQ", "Socket.IO", "Prisma" or "MinIO", use the
Supabase equivalent below.

## Mapping

| Spec / phase prompt says                    | Build it with                                                                                                                                                    |
| ------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| REST endpoint, controller, guard            | **Postgres RPC function** (`security definer`, checks `auth.uid()` and group permission) or direct table access under RLS                                        |
| `@RequirePermission('SCHEDULE')`            | SQL helper `public.has_permission(group_id, 'SCHEDULE')` used in RLS policies and RPCs (Phase 3)                                                                 |
| Prisma model + migration                    | SQL migration in `supabase/migrations/` (timestamped, never edit an applied one)                                                                                 |
| JWT access + refresh tokens                 | Supabase Auth sessions (`jwt_expiry = 900`, refresh-token rotation on), stored by supabase_flutter via `flutter_secure_storage` (phone) and by supabase-js (web) |
| OTP request/verify, Redis, rate limits      | `supabase.auth.signInWithOtp({ phone })` / `verifyOtp`; limits in `[auth.rate_limit]`; per-number limit via a Send SMS auth hook (Phase 1)                       |
| SmsProvider interface                       | Built-in Twilio / MessageBird / Vonage / TextLocal, or Africa's Talking through a **Send SMS auth hook** Edge Function                                           |
| `POST /contacts/match`                      | Edge Function `contacts-match`: receives E.164 numbers over TLS, hashes with a secret pepper, compares, **stores nothing** (Phase 1)                             |
| Socket.IO chat, typing, receipts            | Supabase **Realtime**: `postgres_changes` for messages/receipts, `broadcast` + `presence` for typing (Phase 4)                                                   |
| MinIO / S3 uploads                          | Supabase **Storage** buckets with storage RLS policies (profile photos, chat images, private medical notes)                                                      |
| BullMQ jobs (expiry, reminders, status end) | **pg_cron** schedules calling SQL functions or Edge Functions                                                                                                    |
| Push notifications                          | Edge Function that calls the Firebase Cloud Messaging (FCM) API, triggered by a database webhook / `pg_net` on `notifications` inserts                           |
| Scheduling engine (Phase 8)                 | Pure TypeScript in `packages/shared` (unit-tested with Jest) and run by Edge Function `auto-fill`                                                                |
| `RecurrenceService` (Phase 5)               | `rrule` in `packages/shared`; used by the app (preview) and Edge Functions (slot generation)                                                                     |
| AuditLog service                            | `audit_log` table written by triggers / inside RPCs; readable only by the group Owner                                                                            |
| e2e tests with supertest                    | SQL/RLS tests in `packages/db-tests` (PGlite, no Docker) plus Jest tests for Edge Function logic                                                                 |

## Security rules (non-negotiable)

1. Every table in `public` has **RLS enabled**, and unused privileges are revoked (`revoke all ... from anon, authenticated`, then grant back the minimum).
2. The mobile app only ever holds the **anon key**. The `service_role` key is used only inside Edge Functions (as a secret) and never committed.
3. Other users' data is reached only through `security definer` RPCs that check group membership/permission. Always `set search_path = ''` in such functions.
4. Phone numbers of other groups' members are never returned (joint scheduling, FR-61).
5. All times are `timestamptz` in UTC; groups carry an IANA timezone (default `Africa/Kigali`).

## One-time setup (hosted project, no Docker)

1. Create a project at https://supabase.com/dashboard (pick a region near Rwanda/East Africa if offered).
2. **Project Settings -> API**: copy the Project URL and the `anon` public key into `apps/mobile/env.json` (Flutter, see `env.example.json`) and
   `apps/web/.env` (React, see `.env.example`).
3. Link and push the schema from the repo root:
   ```bash
   pnpm supabase login
   pnpm supabase link --project-ref YOUR-PROJECT-REF
   pnpm supabase db push
   ```
4. **Authentication -> Providers -> Phone**: enable it and choose an SMS provider (Twilio is simplest; enter its SID/token).
   Until a provider is set, OTP login cannot send real SMS. For development you can add **test phone numbers with fixed OTPs**
   in the same screen, so no SMS is needed.
5. Optional: `pnpm supabase config push` applies `supabase/config.toml` auth settings (token lifetime, OTP length/expiry) to the hosted project.

## Day-to-day

| Task                    | Command                                             |
| ----------------------- | --------------------------------------------------- |
| New migration           | `pnpm db:new add_groups` then edit the SQL file     |
| Apply to hosted project | `pnpm db:push`                                      |
| Test migrations + RLS   | `pnpm --filter @dutylink/db-tests test` (no Docker) |
| Deploy an Edge Function | `pnpm supabase functions deploy <name>`             |

The db-tests harness replays every file in `supabase/migrations/` on an in-process Postgres (PGlite) with small stand-ins for
Supabase's `auth` schema and roles. It is close to, but not identical to, real Supabase, so also check important flows
on the hosted project.
