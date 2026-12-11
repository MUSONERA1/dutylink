# Releasing DutyLink

Everything below can be done without the agent. Nothing here runs by itself: the workflows
only start when someone presses **Run workflow** in GitHub.

## What is checked on every change (`.github/workflows/ci.yml`)

- Web, shared code and database: lint, type check, all tests (the database suites run every
  migration on an in-memory Postgres), format check, production web build, `pnpm audit --prod`.
- Phone app: format, analyze, all tests, and an Android debug build.

## One-time setup (needs a person)

1. **GitHub repository.** The project is local only; create a repository and push `main`.
2. **Repository secrets** (Settings → Secrets and variables → Actions):
   | Secret                                                                                           | Used for                                |
   | ------------------------------------------------------------------------------------------------ | --------------------------------------- |
   | `SUPABASE_URL`, `SUPABASE_ANON_KEY`                                                              | web and phone builds (public values)    |
   | `SUPABASE_DB_URL`                                                                                | applying migrations (keep it only here) |
   | `ANDROID_KEYSTORE_B64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | signing the Android release             |
   | The service_role key is never needed by any workflow and must not be stored as a secret.         |
3. **An environment named `production`** with required reviewers, so a migration cannot be applied
   without a second pair of eyes.
4. **Android signing key** (once, keep the file and passwords safe, losing it blocks updates):
   `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
   then `base64 -w0 upload-keystore.jks` into `ANDROID_KEYSTORE_B64`. For a local release build put
   `android/key.properties` next to the keystore (both are git-ignored):
   ```
   storeFile=upload-keystore.jks
   storePassword=...
   keyAlias=upload
   keyPassword=...
   ```

## The Android signing key (made 2026-12-11)

- The release key exists: `apps/mobile/android/upload-keystore.jks` with its passwords in
  `apps/mobile/android/key.properties` (both git-ignored). A copy is in `D:\academic\dutylink-signing-backup`;
  keep another copy off this computer (USB or cloud). Every APK given to people must be signed with it,
  or their phones refuse the update.
- Certificate SHA-256: `CD:5A:1E:7C:76:C8:43:54:3F:73:83:B0:63:18:55:C9:64:AE:D8:C2:C7:19:29:0F:62:AB:14:4B:57:0E:45:EE`
  (check a build with `apksigner verify --print-certs app-release.apk`).
- Until the stores: share the APK itself (people allow "Install unknown apps"). iPhones need the App Store or
  TestFlight (an Apple developer account).

## Releasing

1. Update the version in `apps/mobile/pubspec.yaml` (`version: 1.0.0+1`: name+build number; the
   build number must grow with every upload).
2. Run the **Release** workflow. Tick _Apply new database migrations_ when the release contains
   new files in `supabase/migrations/`; the workflow tests all migrations first, then waits for the
   `production` reviewer. Migrations are applied before the apps go out, and every migration must
   keep the previous app version working.
3. Download `android-aab` and upload it to the Play Console (internal testing first).
   Download `web-dist` and host it on any static host (Netlify, Cloudflare Pages, Vercel, GitHub
   Pages). Single page app: send every unknown path to `index.html`.
4. iPhone: needs a Mac with Xcode, an Apple developer account and the Firebase plist; see
   `docs/PROGRESS.md` → Needs from human.

## Web dashboard on the Azure VM (since 2026-12-11)

- Address: https://dutylink.southafricanorth.cloudapp.azure.com (VM `websec-vm`, resource group
  `websecurity`, South Africa North). nginx serves `/var/www/dutylink` as its own site
  (`/etc/nginx/sites-available/dutylink`); the VM's default site is untouched. HTTPS by Let's Encrypt,
  renewed automatically by `certbot.timer`.
- Sign in to the VM as `dutylink` with the key `~/.ssh/dutylink_azure` (has sudo).
- Update the site after a change (from the repository root):
  ```
  pnpm build:shared && pnpm --filter @dutylink/web build
  ssh -i ~/.ssh/dutylink_azure dutylink@dutylink.southafricanorth.cloudapp.azure.com "rm -rf /tmp/dutylink-web && mkdir /tmp/dutylink-web"
  scp -i ~/.ssh/dutylink_azure -r apps/web/dist/* dutylink@dutylink.southafricanorth.cloudapp.azure.com:/tmp/dutylink-web/
  ssh -i ~/.ssh/dutylink_azure dutylink@dutylink.southafricanorth.cloudapp.azure.com "sudo rsync -a --delete /tmp/dutylink-web/ /var/www/dutylink/"
  ```

## Store texts and permissions

- Name: **DutyLink**. Short description: _Plan duties, share schedules and chat with your team._
- Permissions and why: **Contacts** (optional, shows which colleagues already use the app; phone
  numbers are compared as one-way hashes and never stored), **Camera / Photos** (profile and
  group pictures, medical notes and task photos the person chooses), **Notifications** (duty
  reminders). The iPhone texts are in `ios/Runner/Info.plist`.
- Account deletion is inside the app (Settings → Delete account), which the stores require.
- Data kept: name, photo, phone number (hash for discovery), duties and messages of the groups the
  person belongs to. Medical notes are visible only to the person and the leaders who handle
  requests.

## Before real users

- Switch phone sign-in from the test numbers to a real SMS provider (Supabase → Authentication →
  Phone) and remove the test numbers; remove the developer sign-in (it only exists in debug builds).
- Apply `20261125000000_phase15_security.sql` if it was not applied yet.
- Have a native Kinyarwanda speaker review `app_rw.arb` and `apps/web/src/locales/rw.json`.
- Give a measured run of auto-fill on the hosted database with a realistic group (500 members,
  1000 slots); the in-memory test took 9.6 s.
- Check push delivery with Firebase on two real phones and the two-phone chat latency.
