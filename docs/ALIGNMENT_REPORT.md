# Alignment report: existing work vs DUTYLINK_GUIDE (v2)

Date: 2026-11-24. Inspected: repository at the moment the guide was added (no git history existed; all work was done in the previous sessions). Backend stays **Supabase** by owner decision (DECISIONS.md), so every NestJS/Prisma/Redis/Docker/OpenAPI item is "replaced", not "missing".

## What exists

| Area                    | State                                                                                                                                                                                                        |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Mobile                  | Flutter (Riverpod, go_router, Material 3, ARB en, supabase_flutter, flutter_secure_storage), 4 placeholder tabs, "API connected" check, 7 tests, runs on a TECNO BF6 phone. Already Flutter, no port needed. |
| Web                     | React + Vite + TS, React Router, TanStack Query, plain CSS, side menu, "API connected", 5 Vitest tests, production build works.                                                                              |
| Backend                 | Hosted Supabase project. Migrations: init (profiles, health) and Phase 1 (phone hash, match_contacts, blocks, devices, delete account, avatars bucket). 41 SQL/RLS tests (PGlite).                           |
| Shared                  | `packages/shared` (zod health schema, constants) — only the web uses it.                                                                                                                                     |
| Docs                    | Old v1 spec/phase files (renamed to `docs/legacy-*-v1.md`), SUPABASE.md.                                                                                                                                     |
| CI                      | GitHub Actions workflow written (web/shared/db job + Flutter job), never run (no remote).                                                                                                                    |
| Old Expo (React Native) | Removed before the first commit; only placeholders. Nothing to port.                                                                                                                                         |

## Differences v1 → v2 that matter here

| Topic                      | Impact on existing code                                                                                            | Fix                                                                         | Size |
| -------------------------- | ------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------- | ---- |
| Tabs                       | Mobile tabs are Chats / My Duties / Groups / Settings; v2 wants Chats / Communities / My Duties & Tasks / Settings | Rename and reorder in Phase 0 realignment                                   | S    |
| Theme                      | Blue seed colour; v2 wants navy #16324F and teal #0B7A64                                                           | Update Flutter and web themes                                               | S    |
| drift empty DB             | Not present                                                                                                        | Add drift with empty database (Phase 0 requirement)                         | M    |
| Web UI kit                 | Plain CSS; v2 wants MUI + i18next                                                                                  | Add MUI and i18next, QR/phone login placeholder                             | M    |
| API contract               | zod schemas instead of OpenAPI                                                                                     | Supabase: `supabase gen types` for web, typed Dart repositories (DECISIONS) | S    |
| Group owner → Group Admin  | No groups exist yet                                                                                                | Build as `admin_user_id` from the start in Phase 2                          | none |
| Hierarchy → Communities    | No groups/hierarchy built yet                                                                                      | Build Communities in Phase 4 per v2                                         | none |
| Post → Duty → Post → Shift | Not built yet                                                                                                      | Build v2 structure in Phase 6                                               | none |
| Permissions                | Role table not built yet                                                                                           | Use v2 permission list (4.3) in Phase 3                                     | none |
| Profiles table             | Matches v2 `User` (phone, hash, name, photo, about, locale, deleted)                                               | None                                                                        | none |
| Database                   | Only test data (profiles: no real users)                                                                           | No reset needed; migrations are additive                                    | none |

## Coverage per phase

| Phase | Coverage | Notes                                                                                                                                           |
| ----- | -------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| 0     | Partly   | See the differences above (tabs, theme, drift, MUI/i18next, types).                                                                             |
| 1     | Partly   | Backend covered; Flutter onboarding, contacts UI, block/delete UI and device registration missing; Phone provider must be enabled by the owner. |
| 2–16  | Missing  | Not started. Guide v2 order is followed from here.                                                                                              |

## Replaced by Supabase (not missing)

NestJS API, Prisma, Redis, BullMQ, MinIO, Socket.IO server, docker-compose, OpenAPI + generated clients, `apps/api`, `packages/api-contract`. See docs/SUPABASE.md for the feature-by-feature mapping and DECISIONS.md for the reasons.
