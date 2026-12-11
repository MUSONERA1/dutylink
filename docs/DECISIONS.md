# DutyLink — Decisions

| Date       | Decision                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            | Reason                                                                                                                                                                                              | Alternatives considered                                                                      |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- |
| 2026-11-23 | Backend is **Supabase only** (Postgres + RLS + RPC + Auth + Realtime + Storage + pg_cron + Edge Functions). Replaces the guide's NestJS, Prisma, Redis, BullMQ, MinIO, Socket.IO, docker-compose and OpenAPI-generated clients. Confirmed again on 2026-11-24.                                                                                                                                                                                                                                                                                                                                                                                                      | Owner instruction; no servers to run, free tier, works without Docker (Docker Desktop does not start on the dev machine). Mapping of every guide feature is in docs/SUPABASE.md.                    | NestJS + Prisma + docker (the guide's original plan).                                        |
| 2026-11-24 | OTP uses Supabase Auth phone login with **test phone numbers and fixed OTP 123456** (free). No paid SMS provider in code or config.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 | Owner wants a free platform; matches guide 1.6 development substitute. Real SMS (Twilio / Africa's Talking) can be added later without code changes except a "Send SMS" hook for per-number limits. | Twilio trial (only verified numbers), Africa's Talking via custom hook (needs paid credit).  |
| 2026-11-24 | Per-number limit of 5 OTP requests/hour (FR-1) is deferred until a real SMS provider and a Send SMS auth hook exist. Supabase enforces 1 code/60 s per user and a project-wide hourly limit.                                                                                                                                                                                                                                                                                                                                                                                                                                                                        | Not enforceable per number with built-in Supabase settings; test numbers send no SMS so there is no cost or abuse risk now.                                                                         | Custom Edge Function in front of OTP request (possible later).                               |
| 2026-11-24 | Contact matching: the app sends normalised E.164 numbers over TLS to the `match_contacts` RPC; the server hashes with a secret pepper (SHA-256), compares and stores nothing. Throttled to 30 lookups/hour/user.                                                                                                                                                                                                                                                                                                                                                                                                                                                    | The guide asks for hashes with a server pepper, which a client cannot compute. Numbers are never stored; pepper never leaves the database.                                                          | Client-side hash with a public salt (weak, enumerable).                                      |
| 2026-11-24 | API contract = generated TypeScript types from the database for the web (`supabase gen types`) and hand-written typed repositories in Dart. No OpenAPI.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             | Supabase exposes PostgREST/RPC instead of a custom REST API.                                                                                                                                        | Writing an OpenAPI spec by hand (duplicate of the database).                                 |
| 2026-11-24 | Web tests use Vitest (as the guide says) and shared TypeScript logic keeps Jest; Flutter tests use flutter_test.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    | Guide section 2.3.                                                                                                                                                                                  |                                                                                              |
| 2026-11-24 | Existing v1 work is kept and realigned (see docs/ALIGNMENT_REPORT.md). Old v1 spec files are renamed docs/legacy-spec-v1.md and docs/legacy-phases-v1.md. The deleted React Native/Expo app is not recreated under legacy/ because it was removed before the first commit and nothing in it is needed (the Flutter app replaced it).                                                                                                                                                                                                                                                                                                                                | Guide 1.3 asks to move replaced code to legacy/; the Expo app only held placeholder screens and a health check.                                                                                     | Recreate it from memory (pointless).                                                         |
| 2026-11-24 | TypeScript database types are not generated yet: `supabase gen types` fails without Docker or a CLI login. Web uses hand-written types for now; generate them once the owner runs `pnpm supabase login`.                                                                                                                                                                                                                                                                                                                                                                                                                                                            | Keeps Phase 0 unblocked; the web only calls `health()` so far.                                                                                                                                      | Hand-rolled generator over PGlite (too much work for little gain).                           |
| 2026-11-24 | Flutter packages chosen for details the guide leaves open: `pinput` (OTP boxes), `phone_numbers_parser` (E.164), `flutter_contacts` 2.x, `image_picker`, drift 2.32 pinned with drift_dev 2.32 (newer drift_dev does not compile against it).                                                                                                                                                                                                                                                                                                                                                                                                                       | Guide 2.3 allows choosing libraries; versions pinned because the latest drift_dev needs a newer drift.                                                                                              | `country_picker` (own small picker is enough), `intl_phone_field`.                           |
| 2026-11-24 | Web uses MUI 9 + i18next + Vitest. Web `sx` is used instead of removed system props (alignItems, fontWeight).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       | Guide 2.2 (MUI, i18next).                                                                                                                                                                           | Plain CSS (previous state).                                                                  |
| 2026-11-24 | `apps/mobile` already Flutter, so v1 Expo code needed no port; drift database is created empty (schemaVersion 1) and filled in Phase 15. Generated `*.g.dart` is excluded from the analyzer.                                                                                                                                                                                                                                                                                                                                                                                                                                                                        | Guide Phase 0.                                                                                                                                                                                      | Skipping drift until Phase 15 (rejected: Phase 0 asks for it).                               |
| 2026-11-24 | Real phone-number OTP login is deferred to the end of the project (owner decision). Until then development and tests use fake data: SQL/RLS tests create fake users in PGlite, and live checks on the phone use email test users created in the Supabase dashboard plus the debug-only "Developer sign-in" and `pnpm dev:profiles`.                                                                                                                                                                                                                                                                                                                                 | Owner instruction: "for now use fake data for testing, real numbers after completing all tasks". Matches guide 1.6 development substitutes.                                                         | Enabling the Phone provider with test numbers now (still possible any time, no code change). |
| 2026-11-24 | **Visual style (owner brief):** backgrounds and surfaces follow the Rwanda National Police website style in both apps: deep navy #1B3168 for headers and primary action blocks (hover #13234D), pure white #FFFFFF canvas with slate text #333333, white navigation with a 1px #E5E7EB border and navy links, hero/page-title banners = photograph under a navy tint rgba(27,49,104,0.85) with bold white heading and a short white accent bar, soft off-white #F4F6F9 with #DEE2E6 borders only for secondary surfaces. Navy #1B3168 replaces the guide's #16324F; teal is kept only as a small accent. Light theme only (dark mode removed). Layout is unchanged. | Owner instruction: change only backgrounds, layering and surface contrast.                                                                                                                          | Keeping dark mode (rejected: the brief defines a white canvas).                              |
| 2026-11-24 | The hero "photograph" is a generated placeholder (assets/images/hero.png in the app, public/hero.png on the web); replace it with a real photo and the navy tint applies automatically. The slim white utility bar and the navy footer from the brief have no counterpart in the current screens (no layout changes allowed), so they are not added.                                                                                                                                                                                                                                                                                                                | No photo supplied; adding bars would change layout.                                                                                                                                                 | Adding a utility bar and footer later if wanted.                                             |
| 2026-11-24 | **Joint duties have no fixed quotas** (owner decision, replaces guide FR-59 / JointQuota). Every group that joined with the code can fill any open slot of the shared duty by hand, one slot at a time or a whole post, until the slot is full; others' filled slots are read-only. Each slot is filled once (atomic), conflicts are checked across all groups, then each group marks Ready, the host Finalizes and each scheduler shares to their own group.                                                                                                                                                                                                       | Owner answer: "may be done manually; one can fill all posts or one by one".                                                                                                                         | Host-set quotas per group (rejected by the owner).                                           |
| 2026-11-24 | **Duties, posts and shifts are saved templates** (owner decision, matches guide FR-23..28): a scheduler creates a duty with its posts and shifts once; every new schedule picks existing duties and a period, never re-creates them.                                                                                                                                                                                                                                                                                                                                                                                                                                | Owner answer.                                                                                                                                                                                       | Re-entering posts for each schedule.                                                         |
| 2026-11-24 | **Build order: scheduling first.** After Phase 4 build Phase 6 (duties/posts/shifts/routines), 8 (board + manual), 9 (auto-fill), 10 (sharing + My Duties), 13 (joint scheduling), then 5 (messaging), 7, 11, 12, 14-16.                                                                                                                                                                                                                                                                                                                                                                                                                                            | Owner priority.                                                                                                                                                                                     | Guide order (messaging first).                                                               |
| 2026-11-24 | **Routines: own small evaluator instead of the Dart `rrule` package** (guide 6.1 / CLAUDE.md said Dart `rrule`). The supported subset (DAILY/WEEKLY/MONTHLY + INTERVAL/BYDAY/BYMONTHDAY, no COUNT/UNTIL/YEARLY) is evaluated in SQL (server truth) and mirrored in `routine.dart` to avoid a new dependency; both must pass the same python-dateutil vectors. Weekly routines count weeks from the first matching weekday on or after the start date.                                                                                                                                                                                                               |
| 2026-11-24 | A new post is saved first and its shifts are added on the next screen (each shift is its own saved item). A shift-level routine override is supported by the API but not yet in the editor UI.                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| 2026-11-24 | **Auto-fill is a SQL function (`auto_fill_schedule`), not an Edge Function** (guide 7.2 says pure TS module): deploying Edge Functions needs a Supabase access token the owner has not provided, and SQL deploys with migrations and is tested in the same PGlite harness. Same algorithm and weights as guide 7.2. Revisit if Edge Functions become deployable.                                                                                                                                                                                                                                                                                                    |
| 2026-11-24 | Status colours for schedule tiles (green filled, orange warning, red needs replacement) are semantic, defined in theme.dart (`statusOk/statusWarn/statusBad`), always paired with an icon.                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| 2026-11-25 | **PDF export is generated on the phone** with the `pdf` and `printing` packages (owner approved finishing all phases; no server PDF because Edge Functions cannot be deployed without an access token). Fonts: Noto Sans Regular/Bold (SIL Open Font License) are bundled in assets/fonts so names with accents and Kinyarwanda letters render. `image` is pinned to 4.8.0 (4.11 needs a newer `archive` than `pdf` allows).                                                                                                                                                                                                                                        |
| 2026-11-25 | **Shared schedules are edited in place with revisions** instead of copy-on-write rows: `schedules.published_revision` (1 when shared, +1 per edit), `schedule_slots.changed_rev`, and a `schedule_revisions` table holding the diff. Same user-visible behaviour as guide FR-35. Swaps use the same revision path.                                                                                                                                                                                                                                                                                                                                                  |

## 2026-11-25: Offline cache is plain JSON files, not drift tables

The phone keeps the last answer of My Duties and My Tasks (the person's own data) as small JSON
files in the app's private folder instead of drift tables. Reason: the cached data is read as one
list per screen and never queried; JSON files need no code generation and cannot get out of step
with the server functions. The empty drift database stays for a later need. Sign-out deletes the
files (not the language choice).

## 2026-11-25: Translations are incremental

French and Kinyarwanda cover the screens a member uses every day (about 107 texts); the leader and
admin screens fall back to English until translated. A native speaker should review the Kinyarwanda
before release. Tests fail on stale keys or mismatched placeholders so a translation cannot break a
sentence.

## 2026-11-25: Private helper functions closed to anon

Migration 20261125000000_phase15_security.sql revokes execute on the private schema from PUBLIC and
anon (the schema is not exposed by the API, this is defence in depth). The hosted database was not
changed by the agent because the tooling asked for the owner's confirmation.

## 2026-11-26: What the community admin may see of a group

Brief 4.4 and V-3: the community admin reads the **shared** schedules and the coverage of every group of the
community, read-only. Never a draft, a chat or a task. Implemented in `can_view_schedule` and in
`community_overview` (numbers only); a group's own members and schedulers are unchanged.

## 2026-11-26: Tables in the chat are messages of kind CARD

A shared schedule or task is posted in the group chat as a message of kind CARD whose body is a small JSON
table (title, subtitle, columns, rows, footer). The chat draws it; an unreadable card shows as plain text.
Long tables are split into several cards that each fit the 4000 character limit, with a real clock per page
so they stay in order.

## 2026-11-26: A duty has no dates of its own

The period of work is chosen when scheduling. A duty created without dates starts today in the database; the
duty form no longer asks for a start or an end.

## 2026-11-30: Kinds of request and who confirms them

Owner request. Each group has kinds of request: Sick and Break (built in, always take the person off duty)
and kinds the admin adds (for example Training), which may or may not take the person off duty. For each
kind the admin may choose members who confirm it; then only they (and the admin) decide it. With nobody
chosen, the leaders with HANDLE_REQUESTS decide, as before. Nobody confirms their own request; a request
from someone who may confirm that kind is confirmed at once. The inbox and the counts show each person
exactly the requests they may decide (`private.can_decide_request`).

## 2026-11-30: Tables, sheets, and a right that belongs to the admin

Owner request (revised the same day). A table has named columns, each needing a number of people, and rows of
one of three kinds: the chosen days of the week (a sheet is one week), the calendar days of an interval chosen
for each sheet (only the chosen days of the week, at most 62 days), or rows the maker names (teams, rooms; the
sheet covers a chosen interval). Each filled copy is a sheet for its period, kept for reuse: a new sheet is
filled by hand, by swapping two people, by copying a past sheet row by row (people who left or are away are
left out), or automatically: least placed on this sheet and the four sheets before, ties drawn at random,
nobody twice in a row, nobody away. A sheet is saved as a draft (members cannot see it), then shared to the
group chat as a table card, to each person placed as a notification, or both. Making tables is the admin's:
MANAGE_TABLES is not a role responsibility (roles keep the nine of the guide); the admin can give it to or
take it from one member (`member_grants`). The kind of rows cannot change once a sheet is saved. Tables are
separate from duty schedules: they cover the other planning a group does by hand and never block or change a
schedule.

## 2026-11-30: Joining by QR code or link is always a request

Owner request. A QR code or invite link never makes anyone a member: it sends a join request (with an optional
note) that is accepted first, in a community group or not (this was already so in the database; the app now
says it plainly and shows the group before asking). In a group of a community only the group admin makes,
shows or stops the link and accepts the requests (not leaders with MANAGE_MEMBERS, not the community admin);
outside a community the leaders who manage members may too. The QR code is read in the app (mobile_scanner,
free) or by the phone camera through the dutylink:// link. Invitations a leader sends to a chosen contact are
unchanged: they are not open links.

## 2026-11-30: Tables are filled with the maker's own data, and rows split into lines

Owner request after trying tables. The steps are: create the data, make the table, fill it. Data lists
(`roster_lists`, per group, reusable by any table) hold the values; each column holds either one data list or
members of the group (kept for tables of people: fair turns and a notification to each person). Each row can be
split into 1 to 6 lines in the other columns, named all or none (Morning, Evening). Places are
"<row>|<line>|<column>"; tables made before became columns of people with one line. Automatic filling spreads
the values of a list over the sheet (least used on this sheet and the four before first, then at random);
people are never twice in the same line. Moving and swapping only happens between places of the same kind. A
data list in use cannot be deleted; removing a value later leaves saved sheets as they are, and copying a past
sheet leaves out values no longer in the data.

## 2026-12-01: One general grid for every table, drawn with TableView

Owner request: "creating all possible tables as in Microsoft Word". A table is now a layout: rows, columns,
merged cells (top-left cell + spans), title rows and columns, column widths and simple styles. Each cell is a
TEXT label, a DATE (a day of the sheet: the sheet's first day plus an offset) or a FILL place (from a data list,
with members, or typed, at most "max" values). A sheet covers "period.days" days from its first day (a Monday
when asked). This replaces the fixed kinds of rows (days of the week, calendar days, own rows, lines per row):
they are now starters that build an ordinary grid, and the existing tables and sheets were converted.
Rules kept on the server (`private.check_layout`): at most 80 rows and 16 columns, merges inside the table,
not overlapping, not crossing the title rows or columns (they stay in place while the rest scrolls), content
only in the top-left cell of a merge. Automatic filling works on the places of data and of people from the
top, row by row (least used first, then at random; people never twice in a row nor on a day they are away,
the day of a row being the date shown on it). A shared sheet is posted as a CARD of version 2 with the grid
(texts, merges, styles); a CARD may now be up to 60,000 characters.
Grid component: `two_dimensional_scrollables` (Flutter team, BSD licence, free): merged cells, pinned rows and
columns, two-way scrolling, lazy building of large tables. Considered and not chosen: pluto_grid/trina_grid
(data grids, weak at merging), Syncfusion DataGrid (paid licence), a hand-made Table widget (no merging, no
pinned titles, everything built at once).

## 2026-12-01: A table is filled by checking values in its cells, on one screen

Owner request after trying the table designer: make the table like in Word, and fill a cell by tapping it and
checking values from the table's data; what is checked shows in the cell at once. The designer and the sheet
are now one screen: the table on top, a panel below for the tapped cell. In a title cell (title rows and
columns, a date, or words written when making the table) the title is written there (or a date of the sheet
shown). In any other cell the panel shows the data lists, the members and "Write"; checking a value puts it in
the cell immediately, and the arrows go to the next cell. The cell becomes a place of that data, and the empty
cells of its column follow, so filling automatically knows what each column holds. A place may hold up to 20
values by hand; "pick" (default 1) is how many filling automatically puts in it. The Layout, Style and Table
tabs keep the word-processor tools. Starters leave the cells under the titles empty.

## 2026-12-01: DutyLink UI, a design system on Flutter and Material 3

Owner request: choose the best framework and design for the app's widgets. Decision: keep Flutter (one codebase
for Android, iOS and the browser) and Supabase; give the app a design system instead of colour overrides.

- Tokens (lib/app/theme.dart): the brand navy and white stay (owner brief); added navySoft for selected states
  and icon tiles, textMuted for secondary text, soft status backgrounds (ok, warn, bad), a spacing scale
  (Space), radii (Radii) and widths (Breakpoints).
- One font, Inter, bundled in assets/fonts (SIL Open Font License, works offline), with a type scale.
- Theme for every common widget: rounded 12 px buttons and fields (fields filled, navy edge when typing), white
  cards with a thin border and 16 px corners (no heavy shadows), chips, list rows, dialogs and bottom sheets
  with rounded corners and a drag handle, floating snack bars, a pill indicator in the navigation, smooth
  page transitions (fade-forwards; Cupertino on Apple).
- Components (lib/app/ui.dart): Section, SurfaceCard, RowsCard, ListRow, IconTile, Pill, Tone, EmptyState,
  ActionTile, SkeletonRows, Readable. New and reworked screens are built from them.
- Adaptive layout: a bottom bar on phones; from 840 px wide a navigation rail on the left (extended with the
  name from 1200 px) and pages kept to a readable width, for Chrome and tablets.
  Changed from the first brief: cards are white with a thin border (no longer the soft off-white), and the
  labels of the places not chosen are grey (the chosen one stays navy).

## 2026-12-06: A table keeps its own data

Owner: "data will not have values; data is what will be selected to be filled in cell". The separate data lists
(a name and its values, made before a table) are gone from the table flow. Each table keeps its own data in its
layout ("data": up to 300 different values of 1 to 80 characters, compared without capitals). In the fill panel
the first choice is "Data": the table's values as checkboxes, and a field "New value … Add" that adds what is
typed to the data (if new) and checks it in the cell at once. Table → Data shows the data one per line to change
or take out values; a value taken out leaves the cells holding it. A place of the table can hold "DATA" (source)
besides members and typed text; the server checks values against the table's data when a sheet is saved, fills
automatically from it, and keeps only values still in it when copying a sheet (migration phase 41). Group data
lists ("LIST") keep working for the tables that already use them, and their page only shows when a group has one.

## 2026-12-06: Layout v2, a visibly different look (owner allowed changing the visual brief)

Owner: "the new design of app you changed nothing, it is still the same", after allowing "it is not must to keep
it as it is now". The navy brand colour, the Inter font and the components stay; the layout around them changes:

- Pages sit on a soft cool grey canvas (#F1F3F8). Everything on it is a white layer: cards with a thin edge
  (#E6E9F0), a soft navy shadow and 16 px corners; list rows are white, so a plain list reads as one white block;
  fields are white with a light edge that turns navy when typing.
- Top bars are white with a bold navy title and a thin line under them (dark status-bar icons), instead of solid
  navy. A group chat keeps its navy banner (the group picture under the navy tint), set on that screen.
- The navigation bar is white with a soft shadow; the chosen place is a solid navy pill with a white icon (the
  rail on wide screens too).
- Home has no top bar: it opens on a navy gradient greeting (photo, "Good morning", name, date, the calendar and
  bell) with the duty of the moment on a glass card and its countdown in a white pill.
- Expandable rows are white (title navy when open) instead of solid navy.
  This replaces "navy headers" and "pure white canvas" of the first brief (CLAUDE.md) at the owner's request.

## 2026-12-07: Tables removed; scheduling is done with duties, posts, shifts and tasks

Owner: "remove those features of creating tables and improve the way duty, post and task features work". Tables
(phases 37, 39, 40 and the never-applied 41) duplicated what duties and tasks already do, with less: no fair
rotation by post, no conflict checks, no reminders, no statistics. They are removed from the app and, by migration
phase 42, from the database (tables, sheets, data lists, the per-member grant and the MANAGE_TABLES right; the
admin's rights are again exactly the nine role responsibilities). Kinds of request (phase 37) stay. Messages that
already carry a shared table stay readable: the chat reads such a card as a plain table (first row as titles).
The 298 app strings nothing used any more were removed; two_dimensional_scrollables is no longer a dependency.

## 2026-12-07: Filling a schedule by ticking people, as the owner liked in tables

What the owner liked in tables (tap a cell, tick what goes in it, see it at once) now drives the duty schedule:

- The board opens on the grid (posts and shifts down, days across); "Show the posts" switches to the post view.
- Tapping any place opens that shift of that day: everybody with a tick box, the people in it first, then the
  free people, then (one tap lower, grouped by reason) people who are busy, away, not allowed or over a limit.
  Ticking fills an open place (the tapped one first); unticking frees the person's place; when all places are
  taken, ticking replaces the person of the tapped place; a locked person must be unlocked first. The server
  still checks every rule and asks for a reason before an exception, exactly as before; undo/redo still work.
- Joint schedules keep the one-place picker, since each group fills only its own places.
- The board's tools carry their names under the icons.
  Duties and tasks are shown as cards with what matters at a glance, and the task day-by-day board keeps all its
  actions in sight (they wrap instead of scrolling sideways).

## 2026-12-07: Good duty rosters from duties and their posts

Owner: "make sure duty works well with its posts to make a good duty roster". A month-long test of a realistic
station (16 people; Main Gate with morning, afternoon and night shifts of two; a night patrol; an office on
weekdays) showed every place filled, nobody in two places, 8 hours of rest kept and hours even, but nights from
2 to 10 per person: the rotation counted turns per post, not per shift. Changes (migration phase 44):

- Auto-fill keeps turns per shift as well: a weight of 8 per turn above the fewest, just under the month's
  workload weight (10), so nights are shared without anybody getting an extra shift. Ten runs with different
  seeds: nights within 3 of each other (mostly 2), hours within one shift.
- A schedule covers one day, one week, two weeks or a month (start day to the day before the same date of the
  next month); still at most 5000 places.
- A post can run on chosen days again (weekdays, some weekdays, every other week, monthly...), but folded under
  "Which days" and every day by default, so creating a post stays as simple as the owner asked on 25 Nov.
- The PDF of a roster longer than a week prints one table per week instead of 31 narrow columns.

## 2026-12-07: Contacts and adding members as in WhatsApp

Owner: "use valid phone numbers, be able to add members and see my contacts that are registered, as WhatsApp
does". The contact lookup (match_contacts, migration phase 45) also returns, for each person found, the number
the phone sent for them; that number is already in the person's address book, so nothing new is revealed, and
the rules stay (pepper hash, never stored, 5000 numbers a call, 30 calls an hour, blocks respected). With it:

- Contacts: people on DutyLink under the name saved in the phone (their own name when none), with photo and
  about; tap to chat. Below, the other contacts with Invite, which opens the phone's SMS app with an invitation
  and the link to the app (APP_LINK at build time, the Google Play page by default); nothing is sent by DutyLink.
- Chats has a New chat button (to Contacts).
- Adding members: search; tick contacts on DutyLink; or type a number not in the contacts: found -> selected and
  invited as usual (the person accepts); nobody -> offer to invite by SMS. Typing a number goes through the same
  lookup, so V-6 (only people I can reach by number) holds.
- url_launcher added for opening the SMS app.
  Real sign-in with any valid number needs a paid SMS provider configured by the owner in Supabase (Twilio,
  Twilio Verify, MessageBird, Vonage or Textlocal; or Africa's Talking through a Send SMS hook). No code depends
  on which one.

## 2026-12-08: Colour v3, contacts on Chats and in Add people

Owner: "designing and colours are not yet sweet as I want, improve it to get people's attention", and "when I
go in chats I can see my contacts who are registered; when adding members I see my contacts: add the users,
invite the others, as WhatsApp does".

- Bright accents next to navy: Rwanda's sky blue (#0088CC) and sun (#D98E00), green (#14915A), violet
  (#6A4BD6) and rose (#D23F66), each with a soft tint; new tones for icon tiles and pills. Navy stays the
  colour of titles and actions; the floating button is sky blue.
- Pictures without a photo (people, groups, communities, direct chats) are initials on a colour of their own,
  always the same for one name.
- Home's greeting goes from navy into sky blue; quick actions, the things that wait for me, the group menu and
  task cards each use their own colour.
- The welcome screen: navy into sky, four bright bubbles (duties, tasks, chat, requests), three short lines on
  what the app does, one white Get started button (no photograph any more).
- Chats: a row of my contacts on DutyLink (first name as saved, tap to chat, See all) or a card to allow
  contacts. Add people also lists the contacts not on DutyLink with Invite (SMS).

## 2026-12-08: App lock, chat lock and disappearing messages

Owner: "security in chats: end-to-end encryption, locking the app, locking chats, disappearing messages, as in
WhatsApp". This step does the last three; encryption follows.

- App lock and chat lock stay on the phone (flutter_secure_storage): nothing about them is sent. They use the
  phone's own fingerprint, face or screen lock through local_auth (MainActivity is a FlutterFragmentActivity,
  AppCompat launch themes, USE_BIOMETRIC). App lock asks when DutyLink starts and when it comes back after the
  chosen time away (immediately, 1 minute, 30 minutes); switching it on or off needs the fingerprint too. A
  locked chat leaves the Chats list for a "Locked chats" row, and asks for the fingerprint when opened from
  anywhere; once opened they stay open until DutyLink goes to the background. A phone without any screen lock
  cannot use either (the person is told to set one).
- Disappearing messages are on the server (migration phase 46): conversations.disappear_seconds (24 h, 7 d,
  90 d), messages.expires_at set when sent; the read policy (so Realtime), list_messages and the chat list skip
  expired messages at once, and pg_cron deletes them every five minutes. Who may change it: either person of a
  direct chat; in a group, who manages the group settings (as WhatsApp lets admins restrict it). A system line
  tells everyone. Pictures of expired messages stay in storage until a later clean-up job (no Storage API from
  SQL).

## 2026-12-08: The group admin makes the kinds of report

Owner: "the group admin is the one who can create things members can report (sick, break, etc.); not every group
must have sick and break; the admin or selected members confirm the report". Changed from phase 37 (where every
group started with Sick and Break and any holder of the group settings right could add kinds):

- No kind is created by itself; private.ensure_request_types is dropped. The admin's screen offers Sick, Break,
  Leave, Training and Day off as one-tap starts, and any other name.
- Only the group admin saves or deletes a kind (delete_request_type); reports already made keep their history.
- Who confirms is unchanged: the admin always; the members chosen for the kind; when none are chosen, the
  leaders who handle requests. Nobody confirms their own report.
- Members see one button per active kind of their group (Sick and Break keep their icons), or a line saying
  the group admin adds them. Groups that already had Sick and Break keep them until the admin deletes them.
- The older call create_availability_request (by SICK/BREAK, used by app versions before phase 37) still works
  so an old phone is not broken; the current app only sends reports of the kinds the admin made.

## 2026-12-08: End-to-end encryption of chats

Owner: "end-to-end encryption as in WhatsApp". Built with the `cryptography` package (pure Dart, audited
primitives), not a home-made cipher:

- Keys: each phone makes an X25519 key pair the first time; the 32-byte private seed stays in the phone's
  secure storage (Android keystore-backed), the public key is published at every start (set_my_e2e_key).
- Sending: the phone asks the server for the public keys of everybody in the chat (conversation_keys; direct and
  group chats only). When everybody has one, the text is locked with a fresh random 256-bit key (AES-256-GCM, the
  chat id as associated data, so an envelope cannot be moved to another chat), and that key is locked for each
  person (including the sender) with a key derived from X25519(sender, person) through HKDF-SHA256 (chat id as
  salt). The envelope "e2e1.<base64url JSON>" holds the sender's public key, nonce, locked text and locked keys.
- Receiving: a layer around the chat API (E2eChatApi) opens envelopes in message lists, replies and the chat list
  previews; the screens never see one. A message locked for another key of mine (a new phone, a reinstalled
  app) shows "can't be read on this phone", as WhatsApp does.
- When somebody in the chat has no key yet (an older app), messages go unencrypted, so nobody misses them; the
  note at the top of the chat says which is the case.
- The server can still see who writes to whom and when (metadata), and the server's own lines (system messages,
  schedule cards, announcements, joint coordination chats) stay readable, as in WhatsApp.
- Not yet: encrypted pictures, warnings when a person's key changes (safety codes), and a key backup so a new
  phone can read old messages.

## 2026-12-10: Dark mode, wallpapers and a messenger layout

Owner: "make it more like messenger apps as WhatsApp: change the background of chats, dark mode...". Decisions:

- The colour tokens became getters of a Palette (light, dark); the app root chooses the palette from Settings →
  Appearance (same as the phone, light, dark), builds the theme from it and remounts the app when it changes, so
  every widget draws again with the new colours (the router keeps the page). `onBrand` (always white) is used for
  text and icons on navy, gradients and photographs; `white` now means "the colour of layers". In the dark look the
  brand blue is lighter (#3D6AD6) so it reads both as text on the dark and as a background under white.
- Pictures without a photo keep the same colour in both looks.
- Chat wallpapers are drawn (no image files): plain, soft gradients, a dots pattern, night; darker in the dark look.
- Chats is the first tab and the start page (as in WhatsApp); badges show unread messages and things waiting.
  This changes the start page from Home (phase 36) to Chats at the owner's request.

## 2026-12-10: Every text translated, Kinyarwanda dates, language on the welcome screen

Owner: "the language is now the phone language... make sure all languages work; for any Kinyarwanda translation
you are not getting well, ask me". Decisions:

- All texts are translated into French and Kinyarwanda (947 were missing in each and fell back to English). A test
  now fails when a new English text has no French or Kinyarwanda version.
- Kinyarwanda glossary used: duty = inshingano, post = umwanya, shift = igihe cy'akazi, schedule = gahunda,
  task = umukoro, group = itsinda, community = umuryango, member = umunyamuryango, admin = umuyobozi,
  request = ubusabe, swap = kugurana, auto-fill = uzuza byikora, disappearing messages = ubutumwa buzimira,
  end-to-end encrypted = burinzwe kuva ku wohereje kugeza ku wakira, wallpaper = ishusho y'inyuma, dark = umwijima.
  The owner confirmed these terms (2026-12-10).
- Dates: intl ships no Kinyarwanda date data, so DateFormat(..., 'rw') threw on every screen with a date. The app
  now registers Kinyarwanda month and day names (CLDR) with the British English formats (24-hour clock, the day
  before the month). Flutter's own widgets (the date picker, back-button tooltips) stay English in Kinyarwanda, as
  Flutter ships no Kinyarwanda for them.
- The language button is on the welcome screen as well as in Settings, so nobody has to sign in in a language
  they cannot read. "Phone language" stays the default.

## 2026-12-10: Request forms made by the group admin

Owner: "sick and break are not a default, remove them; the group admin creates what members can apply for: a form
for any issue, members apply, the admin views the applications and confirms or rejects them". Decisions:

- Nothing exists by default. The Sick and Break that phase 37 gave every group are deleted (requests made with
  them keep their history and their label); the one-tap suggestions in the app are gone; the old RPC that
  reported sickness or a break without a kind of the admin (create_availability_request) is dropped, so every
  request goes through one of the admin's forms.
- A kind of request became a form: name, a text for members, whether it asks for the days, up to 20 questions
  (short answer, paragraph, number, date, yes/no, one of a list with 2–20 choices, photo), each required or not,
  and the people who confirm it (nobody chosen: the admin and the leaders who handle requests, as before).
- Only a form that asks for days can take the person off duty for them; a form without days (equipment, a
  document) never changes schedules.
- The server checks every answer against the form (required, number, real date, yes/no, a listed choice, a photo
  in the sender's own folder) and stores the answers with their questions as they were, so changing a form later
  never changes what somebody answered.
- Photos are answers of type PHOTO in the private bucket. Everybody who may confirm a request can open its photos
  (before, the members chosen for a kind could approve but not see the photo).
- Kinyarwanda: a form is "urupapuro rw'ubusabe" (forms: "impapuro z'ubusabe"), confirmed by the owner (2026-12-10).

## 2026-12-10: Online, typing and last seen, with privacy choices

Owner: "seeing in chat if the user is online, typing, last seen, and options to disable them as WhatsApp does".
Decisions:

- Presence is a heartbeat, not a live socket: while DutyLink is in front the phone calls set_online(true) every
  30 seconds; going to the background it calls set_online(false). "Online" lasts 70 seconds after the last call,
  so a phone that dies stops showing online within about a minute. An open chat asks again every 20 seconds.
- The times and choices are in private.presence, which nobody can read directly; chat_presence answers only the
  two people of a direct chat and applies the choices: last seen to everyone, my contacts (the people whose number
  I have and who were found with it, private.discoveries) or nobody; online to everyone or the same people as last
  seen. As in WhatsApp it works both ways: whoever does not show theirs to somebody does not see that person's.
  People who blocked each other see nothing.
- "Typing…" can be turned off; the phone then sends nothing. The choice is kept on the server so it follows the
  person to every phone, and the phone sends nothing until it knows the choice.
- Group chats keep "Ann is typing…" above the input; online and last seen are shown in direct chats only, as in
  WhatsApp's chat header.
- Kinyarwanda: online = "ari ku murongo", last seen = "aheruka kuboneka … saa …", typing = "ari kwandika…".

## 2026-12-11: Advanced forms, received and feedback, forms from the community

Owner: an image area on forms; group forms only for that group, while the community admin can also make forms and
give them to the groups, each managed by its group admin; forms as a link in the group chat's top bar; delete,
edit; advanced questions (title, date, full names, user id, body, image…); the admin sees everybody who filled a
form, reads each one and answers from a bottom bar (confirm, reject with a reason, received, feedback), each
through a small window; a form can be closed (members who tap it are told the admin closed it). Decisions:

- Full name, member ID (@username, else the phone number) and phone are filled in by the server from the
  profile, whatever the phone sends, so they cannot be faked; they are never "required". A text block shows words
  to members and asks nothing.
- "Received" is not a status of its own: the request stays waiting (PENDING) with a received time, so it can
  still be confirmed or rejected. Pressing Received again opens the feedback window, as the owner described.
- Feedback is a list of messages under the request (who, when, what), sent by whoever may confirm it, before or
  after the decision; each one notifies the member. Rejecting needs a reason in the app (the server still accepts
  a rejection without one from older apps).
- Community forms reuse the library (kind FORM): each chosen group gets a copy (request_types.library_id). The
  group admin chooses who confirms it and opens or closes it; when the community changes the form, the name, text,
  days and questions of every copy follow, while confirmers and open/closed stay the group's. A group admin may
  delete their copy.
- The Forms page of a group has three tabs (fill in, my requests, responses for those who may answer) and a
  Manage button for the admin; the old My status and requests inbox pages remain and use the same pieces.

## 2026-12-11: Ready to be scheduled

Owner: "the duty scheduler or the admin can go to the list of all members and toggle 'ready to be scheduled'".
The switch already existed per member (phase 17, MANAGE_MEMBERS); it is now also allowed to SCHEDULE holders and
shown as one list with search, all on and all off, linked from Schedules and New schedule.

## 2026-12-11: Offline everywhere

Owner: "an offline cache where users can open any link and see everything that was there offline, and see the
new ones when they get internet, like WhatsApp". Decisions:

- One cache under the Supabase client (a custom HTTP client given to Supabase.initialize) instead of one per
  screen: every answer of a reading function (names starting with list_, get_, my_, pending_, community_,
  preview_, and a few more reads) and every table read is kept, per person (the user id from the access token)
  and per question (function, parameters). When the network fails, the kept answer comes back with status 200;
  functions that change something are never answered from the phone, and a refusal of the server is passed on.
  Live things are not kept (online status).
- Encrypted chats stay encrypted in the cache: the kept messages are the envelopes the server sent; the phone
  opens them with its key as usual.
- Pictures are kept by bucket and path (signed links change every hour, the kept file does not): a picture seen
  once is shown from the phone when the server cannot sign a link. A replaced group banner is dropped from the
  phone at once; other pictures are refreshed whenever they are loaded online.
- The offline banner follows the network; while offline the phone tries the server every 20 seconds, and when it
  answers the main lists (chats, groups, Home, communities, duties, tasks, notifications) reload.
- Sign-out wipes the kept answers and pictures (the language stays).

## 2026-12-10: Time limits on calls to the server

Found on the owner's phone: after installing the phase 54–56 build, DutyLink stayed on the loading screen for
minutes although the phone reached the server (ping 0.5 s). A call that stalls (typically the sign-in refresh at
start, on a dead pooled connection) was waited for without end, and Supabase's own note says a hung refresh
blocks every call that needs the token. Decisions:

- Calls to the database and to sign-in give up after 30 seconds and count as a network failure (Supabase then
  keeps the session and retries the refresh; the user is not signed out). Uploads and pictures have no limit.
- A read that has a kept answer waits at most 6 seconds; then the kept answer is shown and the live one replaces
  it for next time, so a slow network never keeps a screen empty.
- The start-up steps (session, profile, contacts step, gate) write one line each to the log, to find a slow start
  on other phones (this TECNO phone filters app logs).

## 2026-12-11: Pins, app lock when not used, deleting, form template, community admin area

Owner request (several parts). Decisions:

- Pinned chats are per person (conversation_state.pinned_at), at most 3, first in my chats, as in WhatsApp.
  Pinned messages are for everybody in the chat, by anyone who may write there, for 24 hours, 7 days or 30 days;
  at most 3 at a time (a 4th unpins the oldest); a line "X pinned a message" is written in the chat. A bar under
  the chat title shows them (tap: the next one; x: unpin). Encrypted messages are opened on the phone as usual.
- App lock: besides "when DutyLink is left for the chosen time", it now also locks when it is open but not touched
  for that time (any touch counts again); choices immediately, 1, 5, 15, 30 minutes, 1 hour.
- Deleting: my notifications are really deleted (one by swiping, or all); an announcement is deleted for
  everybody by its writer, the group admin, or for a community announcement a community admin (copies already
  forwarded to groups stay); a task day I accepted or finished is only taken off my list (hidden_at), the person
  who gave it keeps every record.
- Forms: "not as I want" — a general template whose parts the maker ticks: title, first name, last name, full
  names, user ID, phone, date, time, message (body), image, file; ticked parts come in the template order, the
  maker adds own questions after them and can change everything later. First and last name are typed by the
  member (filled in from the profile on the phone); full names, user ID and phone stay filled in by the server.
  Files go to the private request attachments bucket (now PDF, Word, Excel, text and pictures, up to 10 MB) and
  open in the phone's own viewer. Each form shows by its name in the group's links bar (instead of one "Forms"
  link); the group menu has Forms, where the admin manages forms (tap one: edit, open/close, delete) and members
  find their requests.
- Home shows community admins an area per community they run: groups, group admins (the groups page, where the
  admin of each group is changed), tasks, duties and posts, forms given to groups, announcements.

## 2026-12-10: The logo, and free sign-in SMS

Owner: "use this as our logo" and "I want to start using real phone numbers, as in real life, but free".
Decisions:

- Logo: the owner's image. The app icon uses only the mark (the D with the chat bubble, people and calendar) on
  white, because the words are unreadable at icon size; the full logo with "Duty Link" is kept for documents and
  stores (docs/brand). Inside the app the mark sits beside the name.
- Free real SMS: every SMS someone receives is paid by somebody; the only way without a provider's fees is to
  send from our own SIM card. So: Supabase's Send SMS hook (on the free plan) is a database function that asks
  the SMSGate app (open source, Apache 2.0) on an Android phone with a SIM to send the code, through SMSGate's
  free cloud relay. The cost is the SIM's own SMS price (bundles are cheap). Limits: the phone must stay on,
  charged and online; Android lets an app send about 30 SMS per 30 minutes unless raised with ADB; carriers allow
  roughly 30-200 SMS an hour. That fits a trial and a small organisation; for many sign-ups a paid provider
  (Africa's Talking, Twilio) replaces it by changing only this function.
- The gateway login is a server secret (private.secrets), set by hand, never committed. Firebase was not used:
  its phone sign-in sends SMS only on the paid plan.

## 2026-12-10: Accounts with a password

Owner: "registering full names, phone number and password, verified, then login". Decisions:

- Supabase phone + password accounts: sign-up sends one code to confirm the number; after that people log in with
  number and password, so the SMS gateway is used only for sign-up and forgotten passwords (fewer SMS, and the free
  phone gateway lasts longer).
- The full names are saved right after the code is confirmed (not stored on the account before), so a number that
  was never confirmed never shows up as a person in anybody's contacts.
- Passwords: at least 8 characters, typed twice. People who joined with a code only set a password in Settings, or
  keep logging in with a code.
- Forgotten password: a code signs the person in, then the new password page opens.

## 2026-12-11: Codes by email, the phone number stays the identity

- **Why:** every SMS code costs credit (SMSGate sends from the owner's own SIM; Twilio and Africa's Talking are
  paid). The owner asked for email codes when SMS cannot be free. Email through the project's own SMTP is free:
  a Gmail account with an app password sends about 500 emails a day. Supabase's built-in email only reaches the
  project team and about 2 emails an hour, so it cannot serve real users.
- **Account:** created with email + password (Supabase Auth, "Confirm email" on); the full names and the phone
  number are kept in the account's metadata. The 6-digit code in the email (templates use `{{ .Token }}`) opens
  the account; then `claim_my_phone` (security definer) writes the number on the auth user as confirmed and creates
  the profile with the names. From then on the number + password log in, and contacts find the person by the
  number exactly as before (phone hash, match_contacts).
- **One number, one account:** the function refuses a number used by another account or profile, a second number
  on the same account, and accounts whose email is not confirmed.
- **Known limit:** without SMS the number is not proven to belong to the person. Group admins still approve who
  joins a group. When a paid SMS provider is added later, the number can be proven with a code (Phase 58's Send
  SMS hook is ready, off).
- **Keep on in Supabase:** the Phone provider (phone + password login needs it) with "Enable phone confirmations"
  on, so nobody can create a phone-only account without a code. The Send SMS hook stays off.
- **SMS code sign-in** is no longer offered in the app (it cannot send). The /phone route stays for when SMS is
  turned on.

## 2026-12-11: CI uses the same Flutter as development

- **Pinned Flutter 3.41.6** in `ci.yml` and `release.yml` (it was "latest stable"). Newer stable releases no
  longer export `CupertinoPageTransitionsBuilder` from `material.dart`, so CI failed `flutter analyze` on
  `app/theme.dart` while the code is clean on 3.41.6. Upgrade the local SDK and both workflows together.
- **Phase 34 tests no longer rely on clock precision.** Cards posted in one call get `clock_timestamp()`; PGlite
  can repeat a value within a millisecond, so equal times came back in random order and the test failed on fast
  CI machines. The tests now read cards by page number and check the times never go backwards. Real Postgres
  counts microseconds; the chat order is unchanged.
