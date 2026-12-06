# CLAUDE.md — DutyLink

You are the lead engineer of DutyLink. The complete brief is docs/DUTYLINK_GUIDE.md.
At the start of EVERY session:

1. Read docs/DUTYLINK_GUIDE.md sections 1 and 2 (how to work, tech stack, rules).
2. Read docs/PROGRESS.md to find the current phase and its state.
3. Read the current phase in section 10 and the spec sections it references.
4. Continue the build loop (section 1.4) from where PROGRESS.md says.
   Never contradict docs/DUTYLINK_GUIDE.md. Record decisions in docs/DECISIONS.md.

## Owner overrides (these win over the guide's backend and OTP wording)

The project owner decided, and confirmed again on 2026-11-24 ("we will keep using Supabase, and a free platform for OTP"):

- **Backend = Supabase only.** No NestJS, Prisma, Redis, BullMQ, MinIO, Socket.IO server, docker-compose or OpenAPI-generated clients. Wherever the guide says "endpoint/controller/guard/Prisma/BullMQ/Socket.IO/MinIO/Swagger", build the Supabase equivalent described in docs/SUPABASE.md: SQL migrations + row-level security + security-definer RPC functions, Supabase Auth, Realtime, Storage, pg_cron and Edge Functions. "e2e tests for every endpoint" becomes SQL/RLS tests in packages/db-tests (PGlite, no Docker) plus Edge Function tests.
- **OTP on a free platform:** Supabase Auth phone login with Supabase **test phone numbers and fixed OTP 123456** (guide section 1.6 "development substitute"). A real SMS provider is added later by the owner; nothing in the code may depend on a paid provider.
- Everything else in the guide (product spec, visibility rules V-1..V-6, data model concepts, phases, acceptance criteria, quality bar) applies unchanged. Flutter app in apps/mobile, React dashboard in apps/web.
- Secrets: Flutter reads apps/mobile/env.json, web reads apps/web/.env, database tooling reads supabase/.env. All gitignored; never put the service_role key in a client.
- Windows machine, Git Bash/PowerShell. First Android build is slow (~10 min). Phone: TECNO BF6 over USB (adb).
- **Visual style (owner brief, 2026-11-24):** navy #1B3168 (hover #13234D) headers and primary action blocks, pure white #FFFFFF canvas with #333333 text, white navigation with a 1px #E5E7EB border and navy links, hero/page-title banners with a navy tint rgba(27,49,104,0.85) over a photograph (white bold heading + short white accent bar), soft #F4F6F9 with #DEE2E6 borders only for secondary surfaces. Light theme only. Reuse HeroBanner (app/hero_banner.dart, web/components/HeroBanner.tsx) and the theme files; never hard-code other colours.
- **Layout v2 (owner, 2026-12-06, "it is not must to keep it as it is now"):** the app (Flutter) now uses a soft grey canvas #F1F3F8 with white cards/rows/fields, white top bars with a navy title, a solid navy pill in the navigation and a navy gradient greeting on Home; navy stays the brand colour for actions and accents. Tokens in app/theme.dart; details in docs/DECISIONS.md.
