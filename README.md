# DutyLink

WhatsApp-style group messaging plus duty scheduling: a **Flutter** phone app (Android + iPhone), a **React** web app, and a **Supabase** backend.
Spec: [docs/SPEC.md](docs/SPEC.md) · Phases: [docs/PHASES.md](docs/PHASES.md) · Progress: [docs/PROGRESS.md](docs/PROGRESS.md) · Backend design: [docs/SUPABASE.md](docs/SUPABASE.md)

```
apps/mobile         Flutter (Dart) phone app
apps/web            React + TypeScript (Vite) web app for leaders/schedulers
supabase/           SQL migrations, Edge Functions, config  (the whole backend)
packages/shared     zod schemas and pure TypeScript logic (web + Edge Functions)
packages/db-tests   Jest tests that run the migrations + RLS on an in-process Postgres (no Docker)
```

## Prerequisites

- Node.js 20+ and pnpm 12 (`npm install -g pnpm`)
- Flutter 3.41+ (https://docs.flutter.dev/get-started). Check with `flutter doctor`; accept Android licenses with `flutter doctor --android-licenses`
- A Supabase project (https://supabase.com)
- For the phone: an Android phone with USB debugging, or an emulator; for iPhone builds, a Mac with Xcode

Docker is **not** needed.

## First-time setup

```bash
git clone <repo-url> dutylink && cd dutylink
pnpm install
cd apps/mobile && flutter pub get && cd ../..
```

1. **Keys.** In the Supabase dashboard copy the Project URL and the anon/publishable key (never the service_role key), then:
   - phone app: copy `apps/mobile/env.example.json` to `apps/mobile/env.json` and fill it in
   - web app: copy `apps/web/.env.example` to `apps/web/.env` and fill it in
2. **Database.** Put the **Session pooler** connection string (Connect → Session pooler; it works on IPv4 networks) in
   `supabase/.env` as `SUPABASE_DB_URL` (template: `supabase/.env.example`; URL-encode special characters in the password), then:
   ```bash
   pnpm db:push -- --dry-run     # preview
   pnpm db:push -- --yes         # apply
   ```
3. **Phone login** (needed from Phase 1): Authentication → Providers → Phone. See [docs/SUPABASE.md](docs/SUPABASE.md).

## Run

| What                  | Command                                                              |
| --------------------- | -------------------------------------------------------------------- |
| Phone app on a device | `pnpm mobile:run` (= `flutter run --dart-define-from-file=env.json`) |
| Web app               | `pnpm dev:web` then open http://localhost:5173                       |

Both show **API connected** when they can reach your Supabase project.

## Everyday commands

| Command                                 | What it does                                          |
| --------------------------------------- | ----------------------------------------------------- |
| `pnpm lint` / `pnpm typecheck`          | ESLint / TypeScript (web, shared, db-tests)           |
| `pnpm test`                             | tests for shared logic, database + RLS, and web       |
| `pnpm mobile:analyze` / `mobile:test`   | Flutter analyzer / Flutter tests                      |
| `pnpm --filter @dutylink/db-tests test` | only the SQL migration and RLS tests                  |
| `pnpm db:new <name>` / `pnpm db:push`   | create / apply a migration                            |
| `pnpm format`                           | Prettier (TypeScript/Markdown). Dart: `dart format .` |

## Notes

- pnpm uses a hoisted `node_modules` (`nodeLinker: hoisted` in `pnpm-workspace.yaml`).
- TypeScript is pinned to 5.9 repo-wide (tooling does not support TypeScript 7 yet).
- CI (`.github/workflows/ci.yml`) runs two jobs: web/shared/database checks, and Flutter analyze + tests.
