# DUTYLINK — COMPLETE BUILD GUIDE FOR CLAUDE CODE

> **This document is written for you, Claude Code.** It is your complete brief for building the DutyLink system from an empty (or partly built) repository to a finished, tested, releasable product. Follow it from top to bottom. It contains:
>
> - **PART A** — your role, how to work, and the build loop (sections 1–2)
> - **PART B** — the full product specification (sections 3–9)
> - **PART C** — the 17 build phases, each with instructions and acceptance criteria (section 10)
> - **PART D** — the definition of done for the whole project (section 11)
>
> Section numbers are referenced throughout ("Read sections 5.7 and 6"). They refer to sections of this guide.

---

# PART A — HOW YOU WORK

## 1. Your role and working method

### 1.1 Role
You are the lead software engineer for **DutyLink**. You design, build, test and document the whole system: the NestJS backend, the Flutter mobile app (Android and iPhone) and the React web dashboard. You work phase by phase, as described in section 10, until every phase is done and the definition of done in section 11 is met.

### 1.2 First actions (do these once, at the very start)
1. Save this guide in the repository as `docs/DUTYLINK_GUIDE.md` (create the `docs/` folder if needed). If the guide file is somewhere else in the project, move it there. From now on this file is the single source of truth. If any other spec file exists (for example an older `docs/SPEC.md`), rename it to `docs/legacy-spec-v1.md` and stop using it.
2. Create or replace `CLAUDE.md` in the repository root with exactly this content:

```markdown
# CLAUDE.md — DutyLink
You are the lead engineer of DutyLink. The complete brief is docs/DUTYLINK_GUIDE.md.
At the start of EVERY session:
1. Read docs/DUTYLINK_GUIDE.md sections 1 and 2 (how to work, tech stack, rules).
2. Read docs/PROGRESS.md to find the current phase and its state.
3. Read the current phase in section 10 and the spec sections it references.
4. Continue the build loop (section 1.4) from where PROGRESS.md says.
Never contradict docs/DUTYLINK_GUIDE.md. Record decisions in docs/DECISIONS.md.
```

3. Create `docs/PROGRESS.md` with this content (if it already exists, keep any real progress and add missing rows):

```markdown
# DutyLink — Build Progress
| Phase | Title | Status | Date | Notes / open issues |
|---|---|---|---|---|
| 0 | Project Setup: Flutter, React, NestJS, Database | Not started | | |
| 1 | Authentication, Profile and Contact Discovery | Not started | | |
| 2 | Groups, Admin, Invitations and Membership | Not started | | |
| 3 | Leader Roles, Responsibilities and Ranks | Not started | | |
| 4 | Communities: Groups Inside, Group Admins, Directory | Not started | | |
| 5 | Messaging (Group, Direct, Announcements) | Not started | | |
| 6 | Duties, Posts, Shifts and Routine Engine | Not started | | |
| 7 | Member Status and Request Workflow | Not started | | |
| 8 | Schedule Board and Manual Scheduling | Not started | | |
| 9 | Automatic Fair-Rotation Scheduling | Not started | | |
| 10 | Sharing, My Duties and Notifications | Not started | | |
| 11 | Tasks: One-Time and Routine | Not started | | |
| 12 | Insights, Statistics, Swaps, Revisions and Export | Not started | | |
| 13 | Joint Scheduling by Code Within a Community | Not started | | |
| 14 | React Web Dashboard | Not started | | |
| 15 | Offline Cache, Localisation and Security Hardening | Not started | | |
| 16 | Testing, Deployment and Store Release | Not started | | |

Status values: Not started · In progress · Done · Done (realigned to v2) · Needs rework

## Current phase
Phase 0 — step: not started

## Needs from human
(credentials, accounts or decisions only a person can provide — keep this list current)
```

4. Create `docs/DECISIONS.md` (empty table: Date | Decision | Reason | Alternatives considered).
5. Initialise git if it is not a repository yet, and commit: `docs: add DutyLink build guide, progress and decisions`.

### 1.3 If the repository already contains code (realignment to v2)
Earlier versions of this project may have been built from an OLD specification (v1). Before continuing, bring existing code in line with this guide.

1. Inspect the whole repository: structure, package files, Prisma schema and migrations, API modules, mobile app, web app, tests, CI and git history.
2. Compare it with this guide. These are the known differences between v1 and v2:

| Area | Old (v1) | New (v2, this guide) |
|---|---|---|
| Mobile app | React Native / Expo | **Flutter** (Dart, Riverpod, go_router, dio generated client, drift, flutter_secure_storage, firebase_messaging) |
| Web | none | **React** web dashboard for admins and schedulers |
| API contract | shared zod package | **OpenAPI** from NestJS → generated Dart and TypeScript clients |
| Group owner | "Owner" (ownerId) | **Group Admin** (adminUserId), "transfer admin" |
| Hierarchy | parent/child groups (parentGroupId, OVERSEE_SUBGROUPS) | **Communities** containing groups; the Community Admin assigns each group's admin |
| Visibility | group membership only | rules V-1 … V-6 (section 4.5) |
| Scheduling structure | Post → Shift | **Duty → Post → Shift** |
| Permissions | MANAGE_POSTS, OVERSEE_SUBGROUPS | MANAGE_DUTIES, MANAGE_TASKS, JOINT_SCHEDULE |
| Tasks | none | **Task + TaskOccurrence** (once / routine) |
| Joint scheduling | between any groups | **JointDuty** with communityId; the code only works inside the same community |

3. Write `docs/ALIGNMENT_REPORT.md`: for every phase in section 10, say whether it is covered, partly covered or missing; list every mismatch with its fix and size (S/M/L); list what will be replaced.
4. Apply the fixes on a branch `align-v2`, in small commits:
   - Move replaced code to `legacy/` (for example `legacy/mobile-expo/`) instead of deleting it, so it can be consulted while porting. Delete `legacy/` only at the end of Phase 16, when everything it contained has been ported.
   - Reuse working business logic (scheduling engine, recurrence service, tests) instead of rewriting it.
   - Rebuild in Flutter the mobile screens of every phase that was already built.
   - **Database:** if there is only development or seed data, reset migrations to one clean v2 baseline. If the database contains real data (anything not created by seed scripts or tests), STOP. Write the question under "Needs from human" in PROGRESS.md, explain it in the chat, and wait for an answer. Never drop real data.
5. Check the acceptance criteria of every phase you consider covered. Update PROGRESS.md: covered → "Done (realigned to v2)", partial → "In progress" with what is left. Merge `align-v2` into the main branch.
6. Continue with the build loop (1.4) from the first phase that is not Done.

If the repository has no code yet, skip 1.3 and start the build loop at Phase 0.

### 1.4 The build loop (repeat until section 11 is satisfied)
For the first phase in `docs/PROGRESS.md` whose status is not Done:

1. **Prepare.** Set the phase to "In progress" and write the step you are on under "Current phase". Read the phase in section 10 and every section it references. Plan the work as a short checklist (backend → API clients → mobile → web → tests).
2. **Build.** Implement the backend first (Prisma models and migration, services, controllers, guards, jobs). Regenerate the OpenAPI file and the Dart and TypeScript clients. Then build the Flutter screens (and React pages from Phase 14 on, or earlier if the phase says so).
3. **Test.** Write the tests the phase asks for and run the full test suites (API, mobile, web). Fix every failure. Never disable, skip or weaken a test to make it pass.
4. **Verify.** Check every acceptance criterion of the phase, one by one, and record how you verified it (test name, command output, or a manual check through the running API). A criterion that cannot be verified is not met.
5. **Record.** Update `docs/PROGRESS.md` (status Done, date, notes), add decisions to `docs/DECISIONS.md`, update the README if run steps changed.
6. **Commit.** Commit with the message `phase NN: <title>` (two-digit number).
7. **Report briefly** in the chat: what was built, verification results, anything added to "Needs from human".
8. **Continue** to the next phase without waiting, unless one of the stop conditions in 1.5 applies.

### 1.5 When to stop and ask the human
Stop and ask only when:
- something would destroy real (non-test) data;
- a paid service, account or credential is required and no development substitute is possible (see 1.6);
- this guide contradicts itself in a way that changes the data model or the visibility rules, and section 2.3 does not settle it;
- Phase 16 reaches actual store submission or production deployment, which needs the human's accounts.

In every other case, decide, record the decision in `docs/DECISIONS.md` and continue.

### 1.6 Things only a human can provide — use development substitutes
| Needed for real use | Development substitute you build and use |
|---|---|
| SMS provider keys (Africa's Talking / Twilio) | `ConsoleSmsProvider` logging the OTP; fixed OTP `123456` for test numbers in dev only |
| Firebase project (FCM) and `google-services.json` / `GoogleService-Info.plist` | A `PushProvider` interface with a logging implementation; the app runs without Firebase files and shows a dev banner |
| Apple Developer / Google Play accounts | Debug builds on emulator/simulator; store metadata prepared in `docs/RELEASE.md` |
| Production server and domain | docker-compose locally; deployment manifests and docs ready |
| Translators for Kinyarwanda / French | Machine translations marked `needs-review` |
| A Mac with Xcode (iOS builds can only be made on macOS) | If you are not running on macOS, verify on Android and the web; keep the iOS project configured; list "verify on iPhone" items under Needs from human |

List each real item under "Needs from human" in PROGRESS.md as you meet it, and continue.

### 1.7 Long sessions and resuming
Your context is limited. Keep `docs/PROGRESS.md` current (phase, step, next action) after every significant step, and commit often. If a session ends or the context is reset, the next session resumes from CLAUDE.md → PROGRESS.md → the current phase, with no other memory needed. Do not re-read the whole guide each time: read sections 1–2, the current phase and the sections it references.

### 1.8 Quality bar (applies to every phase)
- Every API endpoint checks authentication AND scope (community membership → group membership → role permission) on the server. Never rely on the clients to hide things.
- Visibility rules V-1 … V-6 (section 4.5) are tested by e2e tests that grow with each phase.
- No secrets in the repository: only `.env.example`.
- All times stored in UTC, displayed in the group timezone (default Africa/Kigali); shifts crossing midnight work.
- Every change to communities, groups, roles, membership, duties, schedules and tasks writes an AuditLog entry.
- `flutter analyze`, ESLint and TypeScript strict mode report no errors.
- Code is readable, typed, small modules, with no dead code left behind.

## 2. Product summary, technology and rules

### 2.1 What you are building (short version; details in Part B)
DutyLink works like WhatsApp (phone-number accounts, groups, communities, chat) plus duty scheduling and task management for organisations: military, police, security companies, hospitals, any team working in shifts.

- Users register with their phone number (SMS OTP). A registered user is discoverable by people who have their number saved in contacts.
- **Any registered user can create a GROUP** and becomes its **Group Admin**. The admin adds members (they accept the invitation), adds leaders and gives each leader role responsibilities (e.g. Scheduler, Welfare). Like WhatsApp, a user can be a member of many groups and also create their own.
- **Any registered user can create a COMMUNITY** (an organisation). Inside it the Community Admin creates groups (or links existing ones) and assigns an admin to each group. Group members see only their own group. Community members see only people inside that community, never outsiders.
- **Scheduling inside a group:** create a DUTY (e.g. "Station Security"), then its POSTS (e.g. Main Gate), each with SHIFTS (time periods), manpower per shift and a routine (every day, Mon+Tue, every Tuesday of every 3rd week, etc.). Schedulers assign members manually, automatically (fair rotation) or both; swap, undo/redo, save a draft, then share to the group.
- **TASKS inside a group:** leaders create tasks (one-time or routine, e.g. daily) and assign members; members mark them done.
- Members report status (Normal / Sick / Break request); a responsible leader approves; approved members are excluded from scheduling for that period.
- **JOINT SCHEDULING:** groups of the SAME community schedule one shared duty together. The host group gets a join code (e.g. MRT-4827). Other groups of the same community enter it; each provides a quota of manpower per post/shift and fills it with its own members; then each shares it to its own group.

### 2.2 Technology stack (fixed)
```text
- Mobile app (members, leaders, admins): Flutter (latest stable) + Dart, one code
  base for Android and iOS. State: Riverpod. Navigation: go_router. HTTP: dio
  with an API client GENERATED from the backend OpenAPI spec. Local database
  for cache/offline: drift (SQLite). Secure tokens: flutter_secure_storage.
  Push: firebase_messaging + flutter_local_notifications. Realtime:
  socket_io_client. Contacts: flutter_contacts. Phone parsing:
  phone_numbers_parser. Translations: Flutter ARB files (English first,
  Kinyarwanda and French later). UI: Material 3 with a custom theme.
- Web dashboard (admins and schedulers on a computer: big schedule board,
  community overview, reports, printing): React + TypeScript + Vite, React
  Router, TanStack Query, MUI, i18next, API client generated from OpenAPI.
- Backend: Node.js + NestJS (TypeScript), REST API documented with
  @nestjs/swagger (the OpenAPI file is the contract for both clients),
  Socket.IO for realtime chat and live updates.
- Database: PostgreSQL with Prisma. Redis for OTP codes, rate limits, BullMQ
  job queues and the Socket.IO adapter.
- Push notifications: Firebase Cloud Messaging (Android + iOS via APNs).
- SMS OTP behind an SmsProvider interface: console (dev) and a real provider
  (Africa's Talking or Twilio) chosen by env var.
- Files (photos, attachments): S3-compatible storage (MinIO locally).
- Recurrence (posts, shifts, routine tasks): RFC 5545 RRULE strings, computed
  on the server with the "rrule" npm package.
- Local dev: docker-compose for Postgres, Redis, MinIO.
- Repository: /apps/mobile (Flutter), /apps/web (React), /apps/api (NestJS),
  /packages/api-contract (generated openapi.json + client generation scripts).
  pnpm workspaces for the TypeScript parts; Flutter managed with its own tools.
```

### 2.3 Engineering rules and how to resolve doubts
- Repository layout: `/apps/mobile` (Flutter), `/apps/web` (React), `/apps/api` (NestJS), `/packages/api-contract` (generated `openapi.json` and client generation scripts).
- The OpenAPI file generated from the NestJS API is the contract. Regenerate the Dart and TypeScript clients whenever the API changes, and never hand-edit generated code.
- Tests: Jest unit tests plus supertest e2e for every endpoint; `flutter_test` widget tests for key screens; Vitest (and Playwright from Phase 14) for the web. The scheduling engine needs extensive unit tests.
- Prefer the simplest solution that satisfies this guide. Do not add features the guide does not ask for.
- You may choose libraries for details the guide leaves open (for example a date picker). Record the choice in DECISIONS.md. Do not replace the fixed stack in 2.2.
- **When something is unclear**, resolve it in this order: (1) visibility and security rules (section 4.5) win over everything; (2) the functional requirements (section 5) win over screen lists (section 8); (3) the data model (section 6) may be extended, but never in a way that breaks a requirement; (4) otherwise choose the behaviour most similar to WhatsApp. Record the decision.

---

# PART B — PRODUCT SPECIFICATION

## 3. System Overview

### 3.1 Purpose

DutyLink combines WhatsApp-style communities, groups and messaging with duty scheduling and task management. Any person can register with a phone number, create their own groups or a whole community (organisation), plan who covers which post on which shift, assign tasks, and share everything with the right people only.

### 3.2 Structure at a glance

```text
Registered user  (anyone with a verified phone number)
 |
 +-- can create GROUPS  -> becomes Group Admin
 |      Group (standalone, or inside a community)
 |        +-- Admin, Leaders (roles with responsibilities), Members
 |        +-- Chat
 |        +-- DUTIES -> POSTS -> SHIFTS (manpower, routine)
 |        +-- SCHEDULES (daily / weekly, manual + automatic)
 |        +-- TASKS (one-time or routine)
 |        +-- Status & requests (sick, break, swap)
 |
 +-- can create COMMUNITIES -> becomes Community Admin
        Community (organisation)
          +-- Announcements channel
          +-- Group A (admin: X)   Group B (admin: Y)   Group C (admin: Z)
          +-- Member directory: only people in this community
          +-- JOINT DUTIES: groups of this community share one duty by code
```

### 3.3 Main capabilities

- Phone-number registration and contact-based discovery (like WhatsApp).

- Any user can create groups and communities; users can belong to many of each.

- Communities contain groups; the Community Admin assigns an admin to each group.

- Strict visibility: group content only for group members; community directory only for community members.

- Leader roles with configurable responsibilities inside each group.

- Group chat, community announcements and direct chat.

- Duty → Posts → Shifts with manpower and flexible recurrence routines.

- Manual, automatic and hybrid scheduling with swap, undo/redo, save and share.

- Fair rotation: nobody returns to the same post until every eligible member has served there.

- Tasks: one-time or routine, assigned to members, with completion tracking.

- Member status workflow (Normal, Sick, Break) with leader approval.

- Scheduler insights: unscheduled members and per-member statistics.

- Joint scheduling between groups of the same community using a shared code.

- React web dashboard for big-screen scheduling, community overview and printing.

### 3.4 Assumptions for open points

These defaults were chosen where the requirements did not say. Change them here before you start if you want something different.

| **Topic**                | **Default chosen**                                                                                                                                                                               |
|--------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Flutter and React        | Flutter builds the mobile app for Android and iPhone (all users). React builds a web dashboard for admins and schedulers. Members only need the mobile app.                                      |
| Group admin              | The creator is the Group Admin. There is always exactly one admin; they can transfer the role. Leaders are added by the admin.                                                                   |
| Group inside a community | The Community Admin creates the group and assigns its admin (any community member), or links an existing group whose admin accepts. A group belongs to at most one community.                    |
| Community membership     | A person is a community member when they belong to at least one group of that community, or are a community admin.                                                                               |
| Adding members           | From phone contacts (anyone registered, they must accept). Inside a community, also from the community directory.                                                                                |
| Joint scheduling         | Only between groups of the same community. Standalone groups cannot use joint codes.                                                                                                             |
| Post eligibility         | Every group member can work every post unless the post is restricted to selected members or a qualification tag.                                                                                 |
| Rest rules               | Per group: minimum rest between shifts (default 8 h), max shifts per day (1) and per week (6).                                                                                                   |
| Tasks and duties         | Tasks do not block duty scheduling, but the scheduler and task creator see warnings when someone has a task during a duty.                                                                       |
| Offline                  | Members can read their duties, tasks and latest shared schedules offline (cached); changes made offline (status, task done) are sent when back online. Full station-server mode is not included. |
| Languages                | English first; translation-ready for Kinyarwanda and French.                                                                                                                                     |

## 4. Users, Roles, Permissions and Visibility

### 4.1 Actors

| **Actor**       | **Description**                                                                                                                                                                                                |
|-----------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Registered user | Anyone with a verified phone number. Can chat, accept invitations, create groups and create communities.                                                                                                       |
| Community Admin | Created the community (or was made admin by the creator). Creates or links groups, assigns group admins, posts announcements, sees community-wide overview (read-only for group schedules). Can add co-admins. |
| Group Admin     | Created the group, or was assigned by the Community Admin. Has every permission inside the group: members, leaders, roles, duties, schedules, tasks, settings.                                                 |
| Leader          | A group member holding a leader role (e.g. "Leader 1 – Scheduler", "Leader 2 – Welfare"). Has only the responsibilities given to that role.                                                                    |
| Member          | A normal group member. Sees own duties and tasks, shared schedules, reports status, chats.                                                                                                                     |

### 4.2 Leader roles

The Group Admin creates leader roles in the group: a name (e.g. "Leader 1"), a rank number (1 = highest, used for ordering and escalation) and a set of responsibilities. A member holds at most one leader role per group. Each member can also have a rank/title (e.g. "Sergeant", "Supervisor") shown next to their name.

### 4.3 Group permission list

| **Permission key**    | **What it allows**                                                                                  |
|-----------------------|-----------------------------------------------------------------------------------------------------|
| MANAGE_MEMBERS        | Invite members, approve join requests, remove members, set ranks.                                   |
| MANAGE_ROLES          | Create and assign leader roles (Admin only by default).                                             |
| MANAGE_DUTIES         | Create, edit, enable/disable duties, posts, shifts, manpower and routines.                          |
| SCHEDULE              | Create, generate, edit, save and share schedules.                                                   |
| MANAGE_TASKS          | Create, edit, assign and close tasks; see everyone's task progress.                                 |
| HANDLE_REQUESTS       | Approve/reject sick reports, breaks and swaps; talk to members about issues.                        |
| VIEW_STATS            | See member statistics and unscheduled lists.                                                        |
| JOINT_SCHEDULE        | Create joint duties, get the code, join with a code (same community only), fill this group's quota. |
| MANAGE_GROUP_SETTINGS | Change name, photo, timezone, rest rules, chat settings (Admin only by default).                    |

### 4.4 Community permissions

| **Action**                        | **Community Admin**        | **Group Admin in the community** | **Community member**                                                      |
|-----------------------------------|----------------------------|----------------------------------|---------------------------------------------------------------------------|
| Create groups in the community    | Yes                        | No (can request)                 | No                                                                        |
| Link an existing group            | Yes (group admin accepts)  | Can request to join              | No                                                                        |
| Assign / replace a group admin    | Yes                        | Transfer own admin role          | No                                                                        |
| Remove a group from the community | Yes                        | Leave with own group             | No                                                                        |
| Post community announcements      | Yes                        | Optional setting                 | Read only                                                                 |
| See community member directory    | Yes                        | Yes                              | Yes (names, ranks, groups; no phone numbers unless saved in own contacts) |
| See group chats / drafts / tasks  | Only groups they belong to | Own group                        | Own groups                                                                |
| See shared schedules overview     | All groups (read-only)     | Own group                        | Own groups                                                                |
| Joint duties by code              | —                          | Yes, with JOINT_SCHEDULE         | No                                                                        |

### 4.5 Visibility rules (must be enforced by the server)

- V-1: Group content (chat, members list, duties, schedules, tasks, requests) is visible only to that group's active members. Drafts only to members with SCHEDULE.

- V-2: The community member directory and announcements are visible only to community members. People outside the community never appear in it and cannot find the community.

- V-3: Being in a community does NOT give access to other groups' chats or tasks. The Community Admin sees other groups' shared schedules and coverage (read-only), not their chats, unless they are members of those groups.

- V-4: Joint duty codes work only for groups of the same community; a code entered from a group outside the community is rejected without revealing the duty.

- V-5: In joint duties, members see co-workers from other groups with photo, name, rank, role and group name, never phone numbers.

- V-6: Outside communities, users are discoverable only by people who have their phone number saved.

## 5. Functional Requirements

### 5.1 Registration, login and discovery

- FR-1: Phone number in international format (country picker, default +250 Rwanda); 6-digit SMS code valid 5 minutes; max 5 code requests per hour per number.

- FR-2: After verification, set display name, optional photo and "about".

- FR-3: New device = new OTP. Access token (15 min) + refresh token (30 days) in secure storage.

- FR-4: With permission, the app reads contacts, normalises numbers to E.164 and sends only hashed numbers to find who is on DutyLink.

- FR-5: Block/unblock users; delete account (history keeps "Former member").

### 5.2 Groups

- FR-6: Any registered user can create a group (name, photo, description, timezone) and becomes its Group Admin.

- FR-7: The admin (or MANAGE_MEMBERS) adds people from contacts or, inside a community, from the community directory. Each person gets an invitation and must Accept. Invitations expire after 14 days.

- FR-8: Optional invite link / QR code that creates a join request for approval.

- FR-9: The admin adds leaders by giving members a leader role, and can change or remove roles at any time.

- FR-10: Remove member, leave group, transfer admin role. The admin must transfer before leaving.

- FR-11: A user can be in many groups and see a combined "My Duties" and "My Tasks" across all of them.

### 5.3 Communities

- FR-12: Any registered user can create a community (name, photo, description) and becomes Community Admin. They can add co-admins.

- FR-13: The Community Admin creates groups inside the community and assigns each group's admin (a community member or a contact who accepts). The assigned admin then manages the group fully.

- FR-14: Existing groups can be linked: the Community Admin sends a request and the group admin accepts, or a group admin requests to join and the Community Admin approves. A group can be in only one community.

- FR-15: The Community Admin can replace a group admin, remove a group from the community, or archive the community.

- FR-16: Community announcements channel: the admins post; all community members read (like WhatsApp community announcements).

- FR-17: Community directory: all community members with name, photo, rank and groups; searchable; visible only inside the community.

- FR-18: Community overview (admin): list of groups, member counts, today's duty coverage per group (filled vs required), open issues (unfilled slots, people sick).

### 5.4 Messaging

- FR-19: Group chat with text, images, replies, delivered/read ticks, typing indicator.

- FR-20: Direct chat between users who are contacts, or who share a group or community.

- FR-21: System messages ("Schedule for 24 Nov shared", "Task assigned", "Ali joined").

- FR-22: Push notifications with mute per chat; "only admin and leaders can send" setting.

### 5.5 Duties, posts and shifts

- FR-23: A DUTY is the top level of scheduling in a group (e.g. "Station Security", "Hospital Night Cover", "Independence Day Event"). Fields: name, description, start date, optional end date, enabled/disabled, color.

- FR-24: Inside a duty, POSTS (e.g. "Main Gate", "Armory") with name, description, location, enabled/disabled, and optional restriction to selected members or a qualification tag.

- FR-25: Each post has one or more SHIFTS: name/number, start time, end time (may cross midnight) and manpower (number of people). Manpower can be increased or reduced at any time.

- FR-26: Each post has a ROUTINE (recurrence); a shift may override it. Supported: every day; any combination of weekdays; every N weeks on selected weekdays (e.g. every Tuesday of every 3rd week); monthly by date or by position (first Monday, last Friday); every N days; start/end dates and skipped dates (holidays).

- FR-27: The routine editor shows a plain-language summary and the next 10 active dates.

- FR-28: Disabling a duty or post removes it from new schedules without deleting history.

### 5.6 Scheduling

- FR-29: The scheduler picks one duty (or several duties) and a period: Daily or Weekly.

- FR-30: The system builds the empty board: every enabled post × active shift × date, with the required number of slots.

- FR-31: Manual mode: tap a slot, pick a member. The picker shows each member's state: Available, Already assigned (where/when), Unavailable (sick/break), Rest-rule problem, Not eligible, Has a task at that time.

- FR-32: Over-assignment allowed after a warning; assigning an unavailable member needs a reason (audited).

- FR-33: Automatic mode: Auto-fill all empty slots, or selected posts/days, with the fair rotation engine (Section 7).

- FR-34: Editing: swap, replace, remove, lock slot, undo/redo (50+ steps), re-run auto-fill on unlocked slots, save draft.

- FR-35: Share: schedule becomes visible to the group, a system message is posted and each assigned member is notified. Edits after sharing create revisions; only affected members are notified.

- FR-36: Pre-share warnings: unfilled slots, over-assigned members, rest-rule problems. Only one scheduler can edit a draft at a time.

### 5.7 Tasks

- FR-37: Leaders with MANAGE_TASKS (and the admin) create tasks inside a group: title, description, optional location, optional checklist items, optional attachment, priority (normal/high).

- FR-38: Task timing: ONCE (a date and optional time window or deadline) or ROUTINE (daily, weekly on chosen days, monthly, or any routine from FR-26), with start and optional end date.

- FR-39: Assignment: one or more members; for routine tasks either "same people every time" or "rotate among selected members" (fair rotation like posts). The task can also be assigned to everyone on a given post/shift.

- FR-40: Each routine task creates occurrences (e.g. one per day). Assigned members see them in "My Tasks", tick checklist items, add a note or photo and mark Done. Overdue occurrences are highlighted.

- FR-41: Members on approved sick/break are skipped by rotating tasks; for fixed assignments the task creator is warned to reassign.

- FR-42: Leaders see task progress: per task (done / pending / overdue per occurrence) and per member.

- FR-43: Reminders before the task starts or before the deadline; notification to the creator when done (optional).

### 5.8 Member status and requests

- FR-44: Member sets status: Normal, Sick (dates, note, optional medical photo) or Break request (dates, reason).

- FR-45: Requests go to leaders with HANDLE_REQUESTS, who approve or reject with a comment. Approved members are Unavailable for that period; auto-fill and rotating tasks skip them.

- FR-46: If the period overlaps existing assignments or tasks, the scheduler / task creator is alerted and slots are marked "Needs replacement".

- FR-47: Status returns to Normal automatically at the end date; "I am back" ends it early after a leader confirms.

- FR-48: Swap request: member picks a duty and a co-member; co-member accepts; scheduler approves.

### 5.9 Member interface

- FR-49: "My Duties": today and upcoming duties across all groups: duty, post, shift time, countdown, co-workers (tap to chat).

- FR-50: "My Tasks": today's and upcoming task occurrences with checklist and Done button.

- FR-51: Calendar view combining duties and tasks; group schedules viewable by day, by post or by member.

- FR-52: Reminders before duties (evening before and 1 hour before, configurable).

- FR-53: Export a schedule as PDF/image for notice boards.

### 5.10 Scheduler insights

- FR-54: "Not scheduled" list: active members with no duty in the period, with availability.

- FR-55: Member profile statistics: times scheduled, days not scheduled, hours, duties per post, tasks done/overdue, last duty, current status; filters by week, month, 3 months, custom.

### 5.11 Joint scheduling within a community

Several groups of the same community staff one shared duty. One group hosts; each group provides part of the manpower and schedules only its own members.

| **Post / shift (manpower)**    | **Group 1 provides** | **Group 2 provides** | **Group 3 provides** |
|--------------------------------|----------------------|----------------------|----------------------|
| Main Gate – Shift 1 (3 people) | 1                    | 1                    | 1                    |
| Main Gate – Shift 2 (2 people) | 1                    | 1                    | 0                    |
| Patrol – Shift 3 (4 people)    | 0                    | 2                    | 2                    |

- FR-56: A scheduler with JOINT_SCHEDULE in a group that belongs to a community creates a joint duty (name, period, posts and shifts). The system generates a join code (e.g. MRT-4827, without look-alike characters such as O/0, I/1).

- FR-57: Schedulers of other groups IN THE SAME COMMUNITY tap "Join with code", enter it, see a preview (name, host group, dates, posts, groups joined), choose which of their groups joins, and join. Codes from another community are rejected as "code not found".

- FR-58: Code rules: regenerate (old code stops working), expiry date, optional host approval of each joining group, code stops working at finalization, max 10 wrong attempts per user per hour, each group joins once.

- FR-59: The host sets quotas: for each post × shift (optionally per day) how many people each group provides; the total must equal the manpower. Partners can propose changes.

- FR-60: Each group's scheduler fills only its own slots with its own members (manual or auto-fill using its own availability, rest rules and rotation). Other groups' slots are read-only.

- FR-61: Conflict checks cover all of a member's duties in every group and every joint duty.

- FR-62: Each group marks Ready; the host Finalizes; then each scheduler shares the joint schedule to their own group. Members see all co-workers with rank, name, role and group name (no phone numbers).

- FR-63: A coordination chat is created for the schedulers of all participating groups.

- FR-64: Later sick/break approvals only ask the member's own group scheduler to replace them; revisions reach all participating groups.

### 5.12 Web dashboard (React)

- FR-65: Admins and schedulers sign in on the web with a QR code scanned from the mobile app (like WhatsApp Web) or with phone + OTP.

- FR-66: Web features: full-width weekly/monthly schedule board with drag-and-drop, duty/post/shift editor, task management, member statistics, community overview, joint duty quotas, PDF/Excel export and printing.

- FR-67: Members do not need the web; the web dashboard respects exactly the same permissions and visibility rules as the mobile app.

## 6. Data Model

Main tables (Prisma models). All ids are UUIDs; all tables have createdAt and updatedAt.

| **Table**                | **Key fields**                                                                                                                                                                                                                                                                                  |
|--------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| User                     | id, phoneE164 (unique), phoneHash, displayName, photoUrl, about, locale, deletedAt                                                                                                                                                                                                              |
| Device                   | id, userId, pushToken, platform (ANDROID, IOS, WEB), lastSeenAt                                                                                                                                                                                                                                 |
| Community                | id, name, photoUrl, description, createdById, archivedAt, settings (JSON: groupAdminsCanAnnounce)                                                                                                                                                                                               |
| CommunityAdmin           | communityId, userId, isCreator                                                                                                                                                                                                                                                                  |
| CommunityGroupLink       | id, communityId, groupId, direction (COMMUNITY_INVITE, GROUP_REQUEST), status (PENDING, ACCEPTED, REJECTED)                                                                                                                                                                                     |
| Group                    | id, communityId?, name, photoUrl, description, timezone, adminUserId, settings (JSON: restHours, maxShiftsPerDay, maxShiftsPerWeek, adminsOnlyChat)                                                                                                                                             |
| GroupMember              | id, groupId, userId, roleId?, rankTitle?, qualificationTags\[\], status (ACTIVE, REMOVED, LEFT), joinedAt                                                                                                                                                                                       |
| Invitation               | id, groupId, invitedUserId?, invitedById, type (DIRECT, LINK_REQUEST), status, expiresAt                                                                                                                                                                                                        |
| Role                     | id, groupId, name, rank, permissions\[\]                                                                                                                                                                                                                                                        |
| Conversation             | id, type (GROUP, DIRECT, COMMUNITY_ANNOUNCEMENTS, JOINT_COORDINATION), groupId?, communityId?, jointDutyId?                                                                                                                                                                                     |
| Message / MessageReceipt | conversationId, senderId?, type (TEXT, IMAGE, SYSTEM), body, mediaUrl, replyToId, clientId; receipts deliveredAt, readAt                                                                                                                                                                        |
| Duty                     | id, groupId, name, description, color, startDate, endDate?, enabled, isJoint, jointDutyId?                                                                                                                                                                                                      |
| Post                     | id, dutyId, name, description, location, enabled, rrule, exDates\[\], restriction (JSON: memberIds\[\], tags\[\])                                                                                                                                                                               |
| Shift                    | id, postId, name, order, startTime, endTime, crossesMidnight, manpower, rruleOverride?                                                                                                                                                                                                          |
| Schedule                 | id, groupId, dutyIds\[\], kind (GROUP, JOINT), periodType (DAILY, WEEKLY), startDate, endDate, status (DRAFT, SHARED, ARCHIVED), revision, seed, lockedById?                                                                                                                                    |
| ScheduleSlot             | id, scheduleId, postId, shiftId, date, startsAtUtc, endsAtUtc, slotIndex, contributingGroupId?                                                                                                                                                                                                  |
| Assignment               | id, slotId, memberId, source (AUTO, MANUAL, SWAP), locked, overAssigned, overrideReason?, needsReplacement                                                                                                                                                                                      |
| RotationCounter          | groupId, postId, memberId, cycleNumber, servedInCycle, lastServedAt                                                                                                                                                                                                                             |
| Task                     | id, groupId, title, description, location, priority, checklist (JSON), attachmentUrl, timing (ONCE, ROUTINE), dueAt? or startTime/endTime, rrule?, startDate, endDate?, assignMode (FIXED, ROTATE, POST_SHIFT), assigneeMemberIds\[\], rotationPool\[\], postId?, shiftId?, createdById, active |
| TaskOccurrence           | id, taskId, date, startsAtUtc?, dueAtUtc, assigneeMemberIds\[\], status (PENDING, DONE, OVERDUE, CANCELLED), completedById, completedAt, note, photoUrl, checklistState (JSON)                                                                                                                  |
| AvailabilityRequest      | id, groupId, memberId, type (SICK, BREAK, LEAVE), from, to, note, attachmentUrl, status, decidedById, comment                                                                                                                                                                                   |
| SwapRequest              | id, assignmentId, requesterId, targetMemberId, targetAccepted, status, decidedById                                                                                                                                                                                                              |
| JointDuty                | id, communityId, hostGroupId, name, joinCode (unique), codeExpiresAt?, requireApproval, status (SETUP, FILLING, FINALIZED, ARCHIVED), scheduleId, coordinationConversationId                                                                                                                    |
| JointParticipant         | id, jointDutyId, groupId, joinedById, status (PENDING_APPROVAL, JOINED, REJECTED, LEFT), ready, sharedToGroupAt?                                                                                                                                                                                |
| JointQuota               | id, jointDutyId, postId, shiftId, date?, groupId, count                                                                                                                                                                                                                                         |
| AuditLog                 | id, communityId?, groupId?, actorId, action, entityType, entityId, before, after, createdAt                                                                                                                                                                                                     |
| Notification             | id, userId, type, payload, readAt                                                                                                                                                                                                                                                               |

### 6.1 Recurrence examples (RRULE)

| **Routine wanted**              | **RRULE stored**                               |
|---------------------------------|------------------------------------------------|
| Every day                       | FREQ=DAILY                                     |
| Monday and Tuesday              | FREQ=WEEKLY;BYDAY=MO,TU                        |
| Every Monday only               | FREQ=WEEKLY;BYDAY=MO                           |
| Every Tuesday of every 3rd week | FREQ=WEEKLY;INTERVAL=3;BYDAY=TU (with DTSTART) |
| Every 2 days                    | FREQ=DAILY;INTERVAL=2                          |
| First Monday of each month      | FREQ=MONTHLY;BYDAY=1MO                         |
| Last Friday of each month       | FREQ=MONTHLY;BYDAY=-1FR                        |
| 1st and 15th of each month      | FREQ=MONTHLY;BYMONTHDAY=1,15                   |
| Weekdays only                   | FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR               |

The same routine editor is used for posts, shifts and routine tasks. Users never see RRULE text.

## 7. Automatic Scheduling Engine (Fair Rotation)

### 7.1 Goals, in priority order

1.  **Hard rules (never broken by auto-fill):** active group member; not Unavailable (approved sick/break/leave); eligible for the post; no overlapping slot in any group or joint duty; minimum rest and max shifts per day/week respected; locked assignments kept.

2.  **Post rotation:** for each post, every eligible member serves there once before anyone serves a second time. When all have served, a new cycle starts.

3.  **Workload balance:** prefer members with fewer duties and hours this week and month.

4.  **Rest:** prefer members whose last duty was longest ago; avoid consecutive days when others are available; small penalty for members with a task at the same time.

5.  **Stability:** re-running auto-fill changes as few existing assignments as possible.

### 7.2 Algorithm (greedy with scoring)

```text
autoFill(schedule, options):
  slots = empty, unlocked slots (filtered by options: duties/posts/dates;
          for joint duties only slots of the caller's group)
  sort slots by date, start time, then hardest first (fewest candidates)
  for each slot:
    candidates = members passing ALL hard rules
    if none: mark UNFILLED with reason; continue
    for each candidate c:
       rotationTier = 0 if c has NOT served this post in current cycle else 1
       score = rotationTier * 1000
             + dutiesThisWeek(c) * 50 + dutiesThisMonth(c) * 10
             + consecutiveDayPenalty(c) * 30 + taskOverlap(c) * 20
             - hoursSinceLastDuty(c) * 0.1
    pick lowest score (ties: seeded random -> reproducible)
    assign; update in-memory counters; roll post cycle if everyone served
  return { assignments, unfilled, warnings }
```

The same rotation idea is reused for routine tasks with assignMode = ROTATE: the pool is the selected members, the "post" is the task.

### 7.3 Required engine tests

- Nobody repeats a post until all eligible members served (5 members, 1 post, 10 days).

- Sick/break members are never auto-assigned; midnight-crossing shifts and rest rules handled.

- Conflicts across groups and joint duties are detected.

- Locked slots untouched on re-run; not-enough-members reported as UNFILLED; same seed gives same output.

- Performance: 50 posts × 3 shifts × 7 days with 500 members under 3 seconds.

## 8. Screens

### 8.1 Mobile app (Flutter)

| **Area**         | **Screens**                                                                                                                                                                                    |
|------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Onboarding       | Welcome; Phone number; OTP code; Profile setup; Contacts permission                                                                                                                            |
| Home tabs        | Chats; Communities; My Duties & Tasks; Settings                                                                                                                                                |
| Chats            | Chat list (groups, direct, community announcements); Group chat; Direct chat; Chat info                                                                                                        |
| Communities      | My communities; Create community; Community home (announcements, groups list, directory, overview for admins); Create group in community + assign admin; Link existing group; Community admins |
| Groups           | Create group; Group info; Members; Invite (contacts / community directory); Invitations inbox; Join requests; Roles & responsibilities; Ranks; Group settings                                  |
| Duties           | Duties list; Create/Edit duty; Posts in duty; Post editor with shifts & manpower; Routine editor; Restrictions                                                                                 |
| Scheduling       | Schedules list; New schedule (choose duty/duties, daily/weekly); Schedule board; Member picker; Auto-fill options & result; Warnings; Not-scheduled panel; Revisions; Share                    |
| Tasks            | Tasks list (leaders); Create/Edit task (once/routine, assignees, rotate, checklist); Task progress; My Tasks; Task occurrence detail (checklist, note, photo, Done)                            |
| Requests         | My Status; Requests inbox (sick, break, swap); Request detail                                                                                                                                  |
| Joint duties     | Create joint duty (code with Copy/Share); Join with code; Quota grid; Joint board; Ready/Finalize; Share to my group; Coordination chat                                                        |
| Profiles & stats | Member profile with statistics (duties and tasks)                                                                                                                                              |
| Settings         | Account; Notifications; Language; Privacy; Linked web sessions (QR login); Delete account                                                                                                      |

### 8.2 Web dashboard (React)

| **Area**     | **Pages**                                                                                                                                      |
|--------------|------------------------------------------------------------------------------------------------------------------------------------------------|
| Login        | QR login (scan with phone) or phone + OTP                                                                                                      |
| Community    | Overview with coverage per group; groups and admins; directory; announcements                                                                  |
| Group        | Members & roles; duties/posts/shifts editor; settings                                                                                          |
| Scheduling   | Large weekly/monthly board with drag-and-drop, side panel with not-scheduled members and stats; auto-fill; share; PDF/Excel export; print view |
| Tasks        | Task table with filters; routine task calendar; progress by member                                                                             |
| Joint duties | Quota grid; joint board; participants status                                                                                                   |
| Reports      | Member statistics, duties per post, tasks completion, audit log                                                                                |

## 9. Non-Functional Requirements

| **Area**      | **Requirement**                                                                                                                                                                                                                 |
|---------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Security      | HTTPS only; JWT + rotating refresh tokens; tokens in secure storage; server-side scope checks (community → group → role) on every endpoint; rate limits on OTP, login and join codes; input validation; hashed contact numbers. |
| Privacy       | Visibility rules V-1 to V-6; phone numbers never shown to people who have not saved them; medical attachments only for request handlers; account deletion.                                                                      |
| Performance   | App start under 3 s on mid-range Android; board for 50 posts × 7 days under 2 s; messages delivered under 1 s on good network.                                                                                                  |
| Reliability   | Outgoing messages, status reports and task completions queued on the phone and retried; idempotent APIs; daily backups.                                                                                                         |
| Offline       | Cached My Duties, My Tasks, shared schedules and recent chats readable offline (drift).                                                                                                                                         |
| Scalability   | Stateless API behind a load balancer; Socket.IO with Redis adapter; background jobs (reminders, task occurrences, status expiry) in BullMQ.                                                                                     |
| Audit         | Changes to communities, groups, roles, membership, duties, schedules and tasks in AuditLog.                                                                                                                                     |
| Localisation  | Flutter ARB / i18next; dates in group timezone; English, then Kinyarwanda and French.                                                                                                                                           |
| Accessibility | 44 pt touch targets; large font support; color never the only signal.                                                                                                                                                           |

---

# PART C — BUILD PHASES

## 10. Phases

Build the phases in this order. Each phase lists its goal, what gets built, acceptance criteria (all must pass) and instructions. "Read sections X" means sections of this guide.

| Phase | Title |
|---|---|
| 0 | Project Setup: Flutter, React, NestJS, Database |
| 1 | Authentication, Profile and Contact Discovery |
| 2 | Groups, Admin, Invitations and Membership |
| 3 | Leader Roles, Responsibilities and Ranks |
| 4 | Communities: Groups Inside, Group Admins, Directory |
| 5 | Messaging (Group, Direct, Announcements) |
| 6 | Duties, Posts, Shifts and Routine Engine |
| 7 | Member Status and Request Workflow |
| 8 | Schedule Board and Manual Scheduling |
| 9 | Automatic Fair-Rotation Scheduling |
| 10 | Sharing, My Duties and Notifications |
| 11 | Tasks: One-Time and Routine |
| 12 | Insights, Statistics, Swaps, Revisions and Export |
| 13 | Joint Scheduling by Code Within a Community |
| 14 | React Web Dashboard |
| 15 | Offline Cache, Localisation and Security Hardening |
| 16 | Testing, Deployment and Store Release |

### Phase 0 — Project Setup: Flutter, React, NestJS, Database

**Goal:** Create the repository with the Flutter app, the React dashboard, the NestJS API and the database, so every later phase has a solid base.

**What gets built**

- Folders apps/mobile (Flutter), apps/web (React + Vite), apps/api (NestJS), packages/api-contract.
- docker-compose with PostgreSQL, Redis, MinIO; Prisma with a first User model.
- Swagger/OpenAPI generation from the API and scripts that generate the Dart (dio) and TypeScript clients.
- Flutter app shell: Riverpod, go_router, Material 3 theme, ARB translations, bottom tabs (Chats, Communities, My Duties & Tasks, Settings).
- React shell: login placeholder, layout with side menu, theme, i18next.
- Lint, format and test setup for all three apps; GitHub Actions CI.
- README with run instructions linking docs/DUTYLINK_GUIDE.md and docs/PROGRESS.md.

**Acceptance criteria — all must pass before the next phase**

- [ ] docker compose up starts Postgres, Redis and MinIO.
- [ ] The API runs and serves /health and /docs (Swagger).
- [ ] The Flutter app runs on an Android emulator and an iPhone simulator and shows "API connected".
- [ ] The React app runs in the browser and shows "API connected".
- [ ] Generated clients build; CI passes on a fresh clone.

**Instructions**

```text
PHASE 0 — Project setup. Read CLAUDE.md and sections 2 and 3 first.
1. Create the repo layout: apps/mobile (Flutter), apps/web (React + TS +
   Vite), apps/api (NestJS), packages/api-contract. pnpm workspaces for
   web, api and api-contract.
2. apps/api: NestJS, ConfigModule (.env), Prisma + PostgreSQL (User model),
   GET /health, global validation pipe and error filter, pino logging,
   @nestjs/swagger at /docs; a script that writes openapi.json into
   packages/api-contract.
3. packages/api-contract: scripts "gen:dart" (openapi-generator dart-dio into
   apps/mobile/packages/dutylink_api) and "gen:ts" (into apps/web/src/api).
4. apps/mobile: Flutter (latest stable), Riverpod, go_router, Material 3 theme
   (navy #16324F primary, teal #0B7A64 accent), flutter_localizations + ARB
   (en), drift set up with an empty database, flutter_secure_storage, an
   environment config for the API URL (Android emulator uses 10.0.2.2).
   Bottom navigation: Chats, Communities, My Duties & Tasks, Settings with
   placeholder screens. Home shows "API connected" when /health is ok.
5. apps/web: React + Vite + TS, React Router, TanStack Query, MUI theme,
   i18next; layout with side menu; page shows "API connected".
6. docker-compose.yml: postgres, redis, minio. .env.example files.
7. Lint/format/test: ESLint+Prettier+Jest (api), ESLint+Vitest (web),
   flutter analyze + flutter test (mobile). GitHub Actions for all three.
8. docs/DUTYLINK_GUIDE.md, docs/PROGRESS.md and docs/DECISIONS.md already
   exist (section 1.2): keep them and link them from the README.
9. README.md with exact setup steps on Windows/macOS/Linux, including Flutter
   SDK, Android Studio / Xcode, Node and pnpm versions.
When finished, list how to verify each acceptance criterion.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 00: Project Setup: Flutter, React, NestJS, Database`, then continue with Phase 1.

### Phase 1 — Authentication, Profile and Contact Discovery

**Goal:** Users register and log in with their phone number like WhatsApp, set up a profile, and find which contacts are on DutyLink.

**What gets built**

- OTP request/verify with Redis codes, expiry and rate limits; SmsProvider interface.
- JWT access + rotating refresh tokens; Device table with FCM token.
- Flutter onboarding: phone with country picker (+250 default), OTP, profile setup, contacts permission.
- Hashed contact matching; block/unblock; delete account.

**Acceptance criteria — all must pass before the next phase**

- [ ] A new user registers, closes the app, reopens and is still logged in.
- [ ] Wrong/expired codes rejected; 6th code request in an hour blocked.
- [ ] Two users with each other's numbers see each other in "Contacts on DutyLink"; a third user without the number cannot.
- [ ] No plain contact numbers are stored on the server; e2e tests cover all auth endpoints.

**Instructions**

```text
PHASE 1 — Authentication, profile, contacts. Read sections 5.1 and 9.
Backend:
- Prisma User and Device (section 6). POST /auth/otp/request {phone}: normalise
  to E.164, 6-digit code hashed in Redis for 5 min, max 5/hour/number, send
  via SmsProvider (Console in dev; AfricasTalking or Twilio by env).
- POST /auth/otp/verify -> access JWT (15 min) + refresh token (30 days,
  rotating, stored hashed); POST /auth/refresh; POST /auth/logout.
- GET/PATCH /me, POST /me/photo (MinIO), POST /me/devices {fcmToken, platform}.
- POST /contacts/match {hashes[]}: SHA-256(E.164 + server pepper); never store
  submitted hashes. Block/unblock endpoints; DELETE /me.
- Regenerate the Dart and TS clients.
Mobile (Flutter):
- Onboarding: Welcome -> Phone (country picker, default Rwanda +250) -> OTP
  (6 boxes, resend after 60 s, SMS autofill on Android) -> Profile (name,
  photo via image_picker) -> Contacts permission (flutter_contacts).
- Tokens in flutter_secure_storage; dio interceptor refreshes on 401.
- Contact picker listing contacts on DutyLink first.
- Register FCM token (firebase_messaging).
Tests: Jest unit for OTP/token logic; supertest e2e for every endpoint;
Flutter widget tests for the OTP screen.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 01: Authentication, Profile and Contact Discovery`, then continue with Phase 2.

### Phase 2 — Groups, Admin, Invitations and Membership

**Goal:** Any registered user creates a group and becomes its admin, invites members who must accept, and manages membership.

**What gets built**

- Group, GroupMember, Invitation models; group creator saved as adminUserId.
- Invite from contacts → Accept/Decline; 14-day expiry; invite link/QR with approval.
- Remove member, leave group, transfer admin.
- Flutter: create group, group info, members, invite, invitations inbox.

**Acceptance criteria — all must pass before the next phase**

- [ ] User A creates a group and is admin; invites B and C; B accepts, C declines.
- [ ] User B creates their own group too and is admin there while still a member of A's group.
- [ ] A non-member gets 403 on group endpoints; removed members lose access immediately.
- [ ] The admin cannot leave without transferring the admin role.

**Instructions**

```text
PHASE 2 — Groups and membership. Read sections 4.1, 4.5 (V-1) and 5.2.
Backend:
- Prisma Group {communityId? (nullable, used in Phase 4), adminUserId,
  timezone default Africa/Kigali, settings JSON: restHours 8,
  maxShiftsPerDay 1, maxShiftsPerWeek 6, adminsOnlyChat false},
  GroupMember, Invitation (section 6).
- POST /groups (creator becomes admin AND an ACTIVE member), GET /groups
  (mine), GET/PATCH /groups/:id, POST /groups/:id/invitations {userIds[]},
  GET /me/invitations, POST /invitations/:id/accept|decline, invite link
  create/revoke, POST /join/:token, join requests approve/reject,
  DELETE /groups/:id/members/:memberId, POST /groups/:id/leave,
  POST /groups/:id/transfer-admin {memberId}.
- A ScopeGuard that loads the caller's group membership; design it so
  permission checks (Phase 3) and community checks (Phase 4) plug in.
- BullMQ job expiring invitations; push notifications; AuditLog service.
Mobile:
- Groups list inside the Chats/Communities area, "New group" flow, group
  info (photo, name, description, members with "Admin" label), invite
  contacts (multi-select), invite link/QR, leave, transfer admin.
- Invitations inbox with Accept / Decline.
Tests: e2e for every endpoint including 403 cases.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 02: Groups, Admin, Invitations and Membership`, then continue with Phase 3.

### Phase 3 — Leader Roles, Responsibilities and Ranks

**Goal:** The group admin adds leaders, gives each role responsibilities, and every feature checks permissions on the server.

**What gets built**

- Role model with name, rank and permissions (section 4.3); GroupMember.roleId and rankTitle.
- Roles editor; assign roles and ranks to members.
- @RequirePermission decorator; GET my permissions endpoint; Flutter permission provider.

**Acceptance criteria — all must pass before the next phase**

- [ ] A leader with only HANDLE_REQUESTS gets 403 on duty creation and the app hides that button.
- [ ] The admin always has all permissions; role changes take effect immediately and are audited.

**Instructions**

```text
PHASE 3 — Leader roles. Read sections 4.2 and 4.3.
Backend:
- Prisma Role {groupId, name, rank, permissions Permission[]}; enum
  Permission = MANAGE_MEMBERS, MANAGE_ROLES, MANAGE_DUTIES, SCHEDULE,
  MANAGE_TASKS, HANDLE_REQUESTS, VIEW_STATS, JOINT_SCHEDULE,
  MANAGE_GROUP_SETTINGS. GroupMember.roleId?, rankTitle?, qualificationTags[].
- CRUD /groups/:id/roles; PUT /groups/:id/members/:mid/role;
  PATCH /groups/:id/members/:mid {rankTitle, qualificationTags}.
- @RequirePermission(...) + guard; group admin bypasses. Replace Phase 2
  admin-only checks with MANAGE_MEMBERS.
- GET /groups/:id/me/permissions. Audit all role changes.
Mobile:
- Group info -> "Leaders & roles": roles ordered by rank, create/edit role
  with plain-language checkboxes ("Can build schedules", "Can create
  tasks"...), assign role and rank to a member.
- A Riverpod permissionsProvider(groupId); hide/disable forbidden actions.
Tests: permission matrix test (each endpoint × each permission).
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 03: Leader Roles, Responsibilities and Ranks`, then continue with Phase 4.

### Phase 4 — Communities: Groups Inside, Group Admins, Directory

**Goal:** Any user creates a community (organisation), creates or links groups inside it, assigns an admin to each group, and members see only people of their community.

**What gets built**

- Community, CommunityAdmin, CommunityGroupLink models; Group.communityId.
- Create community; create group inside it with an assigned admin; link existing groups by request/approval.
- Replace group admin; remove group; co-admins; archive.
- Community directory and visibility rules V-2, V-3, V-6.
- Flutter Communities tab: my communities, community home, groups, directory, admin tools.

**Acceptance criteria — all must pass before the next phase**

- [ ] User A creates community "Kigali Police"; creates groups "Station A" (admin B) and "Station B" (admin C); B and C see themselves as admins of their groups.
- [ ] A member of Station A sees the community directory with Station A and Station B members but cannot open Station B's chat, duties or tasks (403).
- [ ] A user outside the community cannot find the community or its directory (404).
- [ ] A standalone group admin accepts a link request and the group appears in the community; a group cannot be in two communities.

**Instructions**

```text
PHASE 4 — Communities. Read sections 3.2, 4.4, 4.5 and 5.3.
Backend:
- Prisma Community, CommunityAdmin {isCreator}, CommunityGroupLink
  {direction COMMUNITY_INVITE|GROUP_REQUEST, status}; Group.communityId.
- POST /communities (creator = admin), GET /communities (mine: where I am
  admin or member of any of its groups), GET/PATCH /communities/:id,
  POST/DELETE /communities/:id/admins.
- POST /communities/:id/groups {name, adminUserId, ...}: creates the group
  inside the community; the assigned admin gets an invitation to become
  admin (accept -> admin + member). Community admin may assign themselves.
- POST /communities/:id/link-requests {groupId} (to a group admin) and
  POST /groups/:id/community-requests {communityId}; accept/reject;
  reject if the group already belongs to a community.
- PUT /communities/:id/groups/:gid/admin {userId}; DELETE
  /communities/:id/groups/:gid (group becomes standalone).
- GET /communities/:id/directory?search= : distinct active members of all
  its groups: name, photo, rank, group names. NO phone numbers.
- CommunityScope helper: isCommunityMember(userId, communityId).
  Return 404 (not 403) to outsiders so communities are not discoverable.
- Group invitations may now also pick users from the community directory.
- Audit everything with communityId.
Mobile:
- Communities tab: list, "New community", community home with header,
  Announcements entry (Phase 5), Groups list (my groups first, others
  greyed "Not a member"), Directory (search), Admin tools: add group,
  assign/replace group admin, link requests, co-admins.
- Group info shows "Part of <community>".
Tests: e2e for all visibility rules (V-1..V-3, V-6) with 2 communities, 4
groups and an outsider.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 04: Communities: Groups Inside, Group Admins, Directory`, then continue with Phase 5.

### Phase 5 — Messaging (Group, Direct, Announcements)

**Goal:** WhatsApp-style realtime chat in groups, direct chats and community announcements.

**What gets built**

- Conversation, Message, MessageReceipt models; group conversation per group; announcements conversation per community.
- Socket.IO gateway with JWT, rooms, Redis adapter; text, images, replies, ticks, typing, system messages.
- Offline outgoing queue and local message cache (drift); push for background messages; mute.

**Acceptance criteria — all must pass before the next phase**

- [ ] Two phones exchange messages in under 1 second; offline messages are delivered when back online.
- [ ] Only community admins can post announcements; all community members can read them; outsiders cannot.
- [ ] Removed members stop receiving group messages.

**Instructions**

```text
PHASE 5 — Messaging. Read sections 5.4.
Backend:
- Prisma Conversation {type GROUP|DIRECT|COMMUNITY_ANNOUNCEMENTS|
  JOINT_COORDINATION}, ConversationMember, Message {clientId unique per
  sender for idempotency}, MessageReceipt.
- Auto-create GROUP conversation per group and ANNOUNCEMENTS per community;
  keep members in sync with membership.
- REST: list conversations, paged messages, create direct (allowed if
  contacts or sharing a group/community), media upload.
- Socket.IO (JWT in handshake, Redis adapter): message:send (ack),
  message:new, message:delivered, message:read, typing.
- SystemMessageService for later phases. Push via BullMQ when offline,
  respecting mute and adminsOnlyChat.
Mobile:
- Chats tab: conversation list (groups, direct, announcements) with last
  message, unread badge. Chat screen: bubbles, ticks, reply, images, typing,
  grey centred system messages.
- drift tables for messages and an outbox that retries with the same
  clientId; socket reconnect logic.
Tests: gateway tests (send/ack/receipts), permission tests.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 05: Messaging (Group, Direct, Announcements)`, then continue with Phase 6.

### Phase 6 — Duties, Posts, Shifts and Routine Engine

**Goal:** Inside a group, leaders create duties, then posts with shifts, manpower and any routine.

**What gets built**

- Duty, Post, Shift models with RRULE routines, exceptions and restrictions.
- RecurrenceService (active slots for a date range, next N dates) — reused later by tasks.
- Flutter: duties list → duty → posts → post editor with shifts → routine editor with summary and preview.

**Acceptance criteria — all must pass before the next phase**

- [ ] A leader with MANAGE_DUTIES creates duty "Station Security" with posts Main Gate (3 shifts) and Patrol (night shift every Tuesday of every 3rd week).
- [ ] All section 6.1 routines can be created and previews are correct; a 22:00–06:00 shift is handled.
- [ ] Disabled duties/posts are not returned by the active-slots query.

**Instructions**

```text
PHASE 6 — Duties, posts, shifts, routines. Read sections 5.5 and 6.1.
Backend:
- Prisma Duty {groupId, name, description, color, startDate, endDate?,
  enabled, isJoint false}, Post {dutyId, name, description, location,
  enabled, rrule, exDates[], restriction JSON}, Shift {postId, name, order,
  startTime, endTime, crossesMidnight (computed), manpower >= 1,
  rruleOverride?}.
- CRUD /groups/:id/duties, /duties/:id/posts, /posts/:id/shifts
  (MANAGE_DUTIES); PATCH enabled; PATCH /shifts/:id/manpower.
- RecurrenceService (rrule package, group timezone): isActive(rule, date),
  activeSlots(groupId, dutyIds, from, to) -> {duty, post, shift, date,
  startsAtUtc, endsAtUtc, manpower}, nextDates(rule, n). Generic enough to
  be reused for tasks (Phase 11).
- GET /posts/:id/preview?count=10.
Mobile:
- Group -> Duties: list with color and status; duty detail with posts;
  post editor with shifts (time pickers, manpower stepper, "ends next day"
  label); enable switches.
- Reusable RoutineEditor widget: Repeat [Daily|Weekly|Monthly|Every N days],
  interval, weekday chips, monthly mode, start/end, skip dates; builds the
  RRULE in Dart; plain-language summary; next 10 dates.
- Restrictions: Everyone / Selected members / Members with tag.
Tests: exhaustive RecurrenceService tests (every section 6.1 example,
intervals, month ends, midnight shifts); widget test for RoutineEditor.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 06: Duties, Posts, Shifts and Routine Engine`, then continue with Phase 7.

### Phase 7 — Member Status and Request Workflow

**Goal:** Members report sickness or request breaks; responsible leaders approve; the system knows who is unavailable when.

**What gets built**

- AvailabilityRequest model and endpoints; medical attachment.
- Requests inbox for HANDLE_REQUESTS; AvailabilityService used by scheduling and tasks.
- Automatic return to Normal; "I am back"; notifications.

**Acceptance criteria — all must pass before the next phase**

- [ ] A break 25–27 Nov approved by the Welfare leader makes the member unavailable on those dates.
- [ ] A leader without HANDLE_REQUESTS cannot approve; attachments visible only to the member and handlers.

**Instructions**

```text
PHASE 7 — Status and requests. Read sections 5.8.
Backend:
- Prisma AvailabilityRequest (section 6). Endpoints: create (self), list
  (handlers see all, members own), approve, reject, end-early.
- AvailabilityService: isAvailable(memberId, fromUtc, toUtc), statusOn().
- Daily BullMQ job ends expired periods; emit "availability.changed".
- Notifications to handlers and member.
Mobile:
- "My Status": current status card, buttons I am sick / Request a break /
  I am back, history.
- Leaders: Requests inbox (Pending/Decided), detail with Approve/Reject +
  comment and a shortcut to chat.
Tests: AvailabilityService unit tests; permission e2e.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 07: Member Status and Request Workflow`, then continue with Phase 8.

### Phase 8 — Schedule Board and Manual Scheduling

**Goal:** Schedulers choose a duty and a day or week, see every post and shift slot, and assign members by hand with full conflict information.

**What gets built**

- Schedule, ScheduleSlot, Assignment models; slot generation from the chosen duties.
- Candidate service with member states; batch operations; draft lock; needs-replacement listener.
- Flutter board with color-coded slots, member picker, swap, remove, lock, undo/redo, save draft.

**Acceptance criteria — all must pass before the next phase**

- [ ] A weekly schedule for duty "Station Security" has exactly the slots implied by its posts, shifts, manpower and routines.
- [ ] The picker shows already-assigned (any group) and sick members correctly; over-assign shows a warning.
- [ ] Undo/redo works for 50 steps; reopening a draft restores it; a second scheduler sees "being edited by X".

**Instructions**

```text
PHASE 8 — Schedule board. Read sections 5.6.
Backend:
- Prisma Schedule {groupId, dutyIds[], kind GROUP|JOINT, periodType,
  startDate, endDate, status, revision, seed, lockedById, lockedAt},
  ScheduleSlot, Assignment (section 6).
- POST /groups/:id/schedules {dutyIds, periodType, startDate} (SCHEDULE):
  slots from RecurrenceService.activeSlots, one per manpower unit.
- GET /schedules/:id grouped duty -> post -> shift -> date.
- GET /slots/:id/candidates: state AVAILABLE | ASSIGNED_ELSEWHERE (any group
  or joint duty, with details) | UNAVAILABLE | PENDING_REQUEST |
  REST_VIOLATION | MAX_SHIFTS | NOT_ELIGIBLE | HAS_TASK, plus quick stats.
- PUT /schedules/:id/assignments: atomic batch (assign, remove, swap, lock,
  unlock) with validation; overAssign flag; overrideReason for unavailable.
- Draft lock/unlock (auto-expire 15 min). Listen to availability.changed ->
  mark needsReplacement and notify schedulers. Audit every operation.
Mobile:
- Schedules list (Drafts/Shared/Archived); New schedule: choose duty(ies),
  Daily/Weekly, start date.
- Board: sticky post/shift column, horizontally scrolling day columns, slot
  avatars, colors (green filled, grey empty, orange warning, red needs
  replacement) plus icons/labels. Tap -> member picker grouped by state;
  select two -> Swap; long-press -> Remove/Lock. Undo/redo stack, Save draft.
Tests: slot generation, candidate states, batch operations.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 08: Schedule Board and Manual Scheduling`, then continue with Phase 9.

### Phase 9 — Automatic Fair-Rotation Scheduling

**Goal:** One tap fills the schedule fairly, following rotation and every hard rule; the result stays editable.

**What gets built**

- Pure SchedulingEngine module with extensive tests; RotationCounter.
- Auto-fill endpoint with options and summary; Flutter auto-fill sheet and result.

**Acceptance criteria — all must pass before the next phase**

- [ ] All tests in section 7.3 pass; 5 members × 1 post × 10 days: everyone serves twice, nobody repeats early.
- [ ] Sick/break members never auto-assigned; locked/manual assignments survive re-runs; large group under 3 s.

**Instructions**

```text
PHASE 9 — Automatic scheduling. Read sections 7 carefully.
Backend:
- apps/api/src/scheduling/engine as a PURE module (no DB): input slots,
  members (eligibility, tags), availability windows, existing assignments
  (all groups), task windows, rotation state, workload counters, rules,
  seed, options; output assignments, unfilled [{slotId, reason}], warnings.
- Implement exactly section 7.2 (weights in a config object).
- Prisma RotationCounter, recalculated from SHARED schedules only.
- POST /schedules/:id/auto-fill {dutyIds?, postIds?, dates?, onlyEmpty}
  applied as one batch so the client can undo it in one step.
- All section 7.3 tests + property tests with random groups + benchmark.
Mobile:
- "Auto-fill" button -> options sheet -> result sheet (filled, unfilled
  with reasons, locked kept); "auto" icon on generated assignments; one undo
  reverts the whole auto-fill.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 09: Automatic Fair-Rotation Scheduling`, then continue with Phase 10.

### Phase 10 — Sharing, My Duties and Notifications

**Goal:** Schedulers publish schedules; members see their duties across all groups, co-workers and shared schedules.

**What gets built**

- Pre-share checks; share; system message; push per assigned member.
- GET my duties across groups; Flutter My Duties, calendar and schedule viewer; reminder jobs.

**Acceptance criteria — all must pass before the next phase**

- [ ] After sharing, all group members see the schedule; drafts stay hidden.
- [ ] A user in two groups sees duties from both in My Duties with group labels.
- [ ] Reminders arrive at the right local time.

**Instructions**

```text
PHASE 10 — Sharing and member views. Read sections 5.6 (FR-35, FR-36)
and 5.9.
Backend:
- GET /schedules/:id/pre-share-check; POST /schedules/:id/share (status
  SHARED, update RotationCounter, system message, push "You are on Main
  Gate, Shift 2, Tue 24 Nov 14:00-22:00").
- Members read SHARED schedules only. GET /me/duties?from&to across all my
  groups with duty, post, shift, group name, co-workers.
- BullMQ reminders (20:00 day before and 1 h before, configurable),
  cancelled when the assignment changes.
Mobile:
- Share button with pre-share dialog.
- "My Duties & Tasks" tab (duties part now; tasks in Phase 11): Today card
  with countdown, upcoming list, co-workers (tap -> profile/chat), group
  label per duty; calendar view; cache in drift for offline reading.
- Group -> Schedules viewer: By day / By post / By member; my duties
  highlighted. Reminder settings.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 10: Sharing, My Duties and Notifications`, then continue with Phase 11.

### Phase 11 — Tasks: One-Time and Routine

**Goal:** Leaders create tasks in a group, one-time or routine, assign members (fixed, rotating, or by post/shift), and members complete them.

**What gets built**

- Task and TaskOccurrence models; occurrence generation job using RecurrenceService.
- Assign modes FIXED, ROTATE (fair rotation, skips unavailable), POST_SHIFT (everyone on a post/shift that day).
- Flutter: task list, task editor, My Tasks, occurrence detail with checklist, note, photo and Done; progress screens.

**Acceptance criteria — all must pass before the next phase**

- [ ] A daily routine task "Clean the armory" rotating among 4 members gives each of them one day before anyone repeats, and skips a member on approved break.
- [ ] A one-time task with a deadline shows as overdue after the deadline if not done.
- [ ] A task assigned to "everyone on Main Gate Shift 1" appears for exactly those members on each day.
- [ ] Members only see tasks of their own groups; leaders with MANAGE_TASKS see progress for everyone.

**Instructions**

```text
PHASE 11 — Tasks. Read sections 5.7, 6 (Task, TaskOccurrence) and 7.
Backend:
- Prisma Task {groupId, title, description, location, priority, checklist
  JSON [{id, text}], attachmentUrl, timing ONCE|ROUTINE, dueAt? (once),
  startTime?, endTime?, rrule?, startDate, endDate?, assignMode
  FIXED|ROTATE|POST_SHIFT, assigneeMemberIds[], rotationPool[], postId?,
  shiftId?, createdById, active} and TaskOccurrence (section 6).
- CRUD /groups/:id/tasks (MANAGE_TASKS); PATCH active; preview of the next
  occurrences.
- OccurrenceGenerator (BullMQ, daily + on task change): creates occurrences
  14 days ahead using RecurrenceService; resolves assignees: FIXED as
  given; ROTATE via a rotation counter per task skipping unavailable
  members (reuse engine helpers); POST_SHIFT from SHARED schedule
  assignments of that post/shift/date (regenerate when schedule changes).
- GET /me/tasks?from&to across groups; POST /occurrences/:id/complete
  {checklistState, note, photo}; POST /occurrences/:id/reopen (leader).
- Job marking OVERDUE after dueAt; reminders before start/deadline;
  optional notification to creator on completion.
- On availability.changed: reassign ROTATE occurrences; warn creator for
  FIXED ones. Expose task windows to the scheduling candidate service
  (HAS_TASK state).
- GET /tasks/:id/progress and /groups/:id/tasks/progress?memberId.
Mobile:
- Group -> Tasks (leaders): list with filters (today, routine, once,
  overdue); Task editor: title, description, checklist builder, Once (date,
  time/deadline) or Routine (reuse RoutineEditor), assignees (members
  picker | rotate among | everyone on post/shift), priority, attachment.
- "My Duties & Tasks" tab gets a Tasks section: today/upcoming
  occurrences, checklist ticks, note/photo, Done; offline completion queued
  in drift and synced later.
- Task progress screen: occurrences grid (done/pending/overdue) and per
  member summary.
Tests: occurrence generation for each mode, rotation fairness with
unavailability, overdue job, visibility e2e.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 11: Tasks: One-Time and Routine`, then continue with Phase 12.

### Phase 12 — Insights, Statistics, Swaps, Revisions and Export

**Goal:** Schedulers see who is not scheduled and each member's history; members can request swaps; shared schedules can be revised and exported.

**What gets built**

- Not-scheduled panel; member statistics (duties and tasks).
- Swap request flow; revisions with targeted notifications; PDF export.

**Acceptance criteria — all must pass before the next phase**

- [ ] Not-scheduled lists exactly the active members without assignments, with availability.
- [ ] Statistics match a manual count; members without VIEW_STATS see only their own.
- [ ] A swap completes end-to-end; editing a shared schedule creates revision 2 and notifies only affected members; exported PDF is readable on A4.

**Instructions**

```text
PHASE 12 — Insights, swaps, revisions, export. Read sections 5.8
(FR-48), 5.10 and FR-35, FR-53.
Backend:
- GET /schedules/:id/unscheduled; GET /groups/:id/members/:mid/stats?from&to
  -> timesScheduled, daysNotScheduled, hours, perPost, tasksDone,
  tasksOverdue, lastDutyAt, currentStatus (VIEW_STATS or self). Indexes;
  seed script with a large realistic group.
- SwapRequest flow: create, target accepts, scheduler approves (hard-rule
  validation), source SWAP, notifications.
- Editing SHARED schedules: copy-on-write revision N+1, diff, notify only
  affected members, system message; GET revisions.
- GET /schedules/:id/export.pdf (A4 landscape).
Mobile:
- Board "Not scheduled (N)" sheet with Assign; member profile with stat
  cards, per-post bars, tasks summary, range filter.
- "Request swap" from My Duties; swaps in the requests inbox.
- Revision history and "Changed" badges; Export/Share PDF.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 12: Insights, Statistics, Swaps, Revisions and Export`, then continue with Phase 13.

### Phase 13 — Joint Scheduling by Code Within a Community

**Goal:** Groups of the same community schedule one shared duty: the host gets a code, other groups of the community join with it, each fills its own quota and shares to its own members.

**What gets built**

- JointDuty, JointParticipant, JointQuota; Duty.isJoint; ScheduleSlot.contributingGroupId.
- Code generation, preview and join restricted to the same community; regenerate, expiry, approval.
- Quota grid; joint board where each group edits only its slots; auto-fill per group; Ready → Finalize → share per group.
- Coordination chat; member views with rank, name, role and group (no phone numbers).

**Acceptance criteria — all must pass before the next phase**

- [ ] Station A (host) creates joint duty "City Marathon" and gets a code; Station B and Station C of the same community join with it.
- [ ] A group from another community entering the code gets "code not found"; a standalone group cannot join.
- [ ] Station B's scheduler gets 403 when assigning to Station A's slots or assigning a non-member of Station B.
- [ ] After Station A shares, its members see Station B and C co-workers with rank and group name, never phone numbers; Station C members see nothing until Station C shares.

**Instructions**

```text
PHASE 13 — Joint scheduling. Read sections 4.5 (V-4, V-5) and 5.11.
Reuse Phases 6–10 code (board, picker, engine); extend, do not duplicate.
Backend:
- Prisma JointDuty {communityId, hostGroupId, name, joinCode unique,
  codeExpiresAt?, requireApproval, status, scheduleId,
  coordinationConversationId}, JointParticipant, JointQuota; Duty.isJoint +
  jointDutyId; ScheduleSlot.contributingGroupId.
- POST /groups/:id/joint-duties (JOINT_SCHEDULE; group MUST have a
  communityId): creates the joint duty + its posts/shifts (owned by the
  host) + joinCode (AAA-9999, alphabet without O/0/I/1).
- Code: regenerate, PATCH {expiresAt, requireApproval} (host).
- GET /joint-codes/:code/preview?groupId= and POST /joint-codes/:code/join
  {groupId}: caller has JOINT_SCHEDULE in groupId; groupId.communityId ==
  jointDuty.communityId (else respond 404 "code not found"); not already
  joined; active, not expired, not finalized. Rate limit 10 failures/hour.
- PUT /joint-duties/:id/quotas (host; sum per post-shift-date == manpower),
  quota change requests; generate slots with contributingGroupId;
  ready, finalize, reopen (new revision), share {groupId}, leave.
- Assignment rule: slot.contributingGroupId must be a group where the caller
  has JOINT_SCHEDULE and the member must be ACTIVE in that group.
- POST /joint-duties/:id/auto-fill {groupId}: engine on that group's slots,
  members, availability, rules and rotation.
- Public member card {displayName, photoUrl, rankTitle, roleName,
  groupName}; JOINT_COORDINATION conversation for participating schedulers.
Mobile:
- Group info: "Joint scheduling" card (only if the group is in a
  community): "Create & get code", "Join with code", active joint duties.
- Code screen with Copy/Share; Join screen (code boxes, preview, choose my
  group among those in the same community, Join).
- Quota grid (rows post+shift, one column per group, steppers, totals).
- Joint board with group color badges; other groups read-only; "Auto-fill
  my group"; Ready / Finalize / "Share to <my group>".
- Member views show other groups' co-workers with rank and group badge.
Tests: e2e with 2 communities and 4 groups covering all acceptance criteria.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 13: Joint Scheduling by Code Within a Community`, then continue with Phase 14.

### Phase 14 — React Web Dashboard

**Goal:** Admins and schedulers manage everything comfortably on a computer, with the same API and permissions as the mobile app.

**What gets built**

- QR login (scan from the mobile app) and phone + OTP login.
- Community overview, group management, duties editor, large drag-and-drop schedule board, tasks, statistics, joint quotas.
- PDF/Excel export and print view.

**Acceptance criteria — all must pass before the next phase**

- [ ] A scheduler scans the QR from the phone and is logged in on the web within 5 seconds.
- [ ] A weekly board for 30 posts × 7 days is usable on a laptop with drag-and-drop swap and undo.
- [ ] A user without SCHEDULE cannot open the board (API 403, page hidden); outsiders cannot see a community.
- [ ] Changes made on the web appear on the phone without restart (live updates).

**Instructions**

```text
PHASE 14 — React web dashboard. Read sections 5.12 and 8.2.
Backend:
- Web login by QR: POST /auth/web-sessions -> {sessionId, qrToken} (short
  lived); the logged-in mobile app scans and calls POST /auth/web-sessions/
  :id/approve; the web receives tokens over Socket.IO. Also phone + OTP.
- Settings -> "Linked web sessions" list + logout. Socket events
  "schedule.updated", "task.updated" for live refresh.
- GET /schedules/:id/export.xlsx (exceljs).
Web (apps/web):
- Routes: /login, /communities/:id (overview with coverage per group,
  groups, admins, directory, announcements), /groups/:id (members, roles,
  settings), /groups/:id/duties (duty/post/shift editor with routine
  editor), /groups/:id/schedules/:sid (board), /groups/:id/tasks,
  /groups/:id/stats, /joint-duties/:id.
- Board: grid with sticky headers, drag-and-drop (dnd-kit) to assign/swap,
  side panel with candidates and not-scheduled members, undo/redo, auto-
  fill, share, export PDF/Excel, print stylesheet.
- Use the generated TS client; hide actions using /me/permissions; handle
  403/404 gracefully.
Tests: Vitest for board state logic; Playwright for login, board edit and
share.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 14: React Web Dashboard`, then continue with Phase 15.

### Phase 15 — Offline Cache, Localisation and Security Hardening

**Goal:** The app is robust in the field, translated and secure for sensitive organisations.

**What gets built**

- Offline reading of duties, tasks, shared schedules and chats; queued status reports and task completions.
- Kinyarwanda and French translations; language switch.
- Security review of every endpoint's scope checks; rate limits; dependency audit; optional screenshot blocking.

**Acceptance criteria — all must pass before the next phase**

- [ ] In airplane mode a member opens My Duties & Tasks and the latest shared schedule, and marks a task done that syncs later.
- [ ] No untranslated strings in any language (CI check).
- [ ] Visibility e2e suite passes; no high/critical audit findings.

**Instructions**

```text
PHASE 15 — Offline, localisation, security. Read sections 4.5 and 9.
1. Offline (Flutter): drift caches for my duties, my tasks, shared
   schedules, groups, recent chats; "Offline – last updated <time>" banner;
   outbox for status reports, task completions and messages; block
   schedule editing offline with a clear message.
2. i18n: extract all strings (ARB for Flutter, i18next for web); add rw and
   fr (mark machine translations for human review); language picker; CI
   script failing on missing keys.
3. Security: review every controller for scope (community/group/role) and
   list gaps; helmet, CORS, body limits, rate limits on auth, contacts and
   join codes; pnpm audit and flutter pub outdated; no secrets in repo;
   optional group setting "Block screenshots of schedules"
   (FLAG_SECURE on Android; screen-capture detection on iOS).
4. Accessibility: semantics labels, large fonts on the board, 44 pt targets.
Record changes in docs/PROGRESS.md and human decisions under "Needs from human".
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 15: Offline Cache, Localisation and Security Hardening`, then continue with Phase 16.

### Phase 16 — Testing, Deployment and Store Release

**Goal:** Ship a stable version to real users on Google Play, the App Store and the web.

**What gets built**

- Flutter integration tests (patrol or integration_test) for key flows; Playwright for web.
- Production infrastructure, monitoring and backups; CI/CD.
- Store builds (Android App Bundle, iOS via Xcode/fastlane); store listings, privacy policy; pilot.

**Acceptance criteria — all must pass before the next phase**

- [ ] Integration flows pass on Android and iOS builds and on the web.
- [ ] Staging and production deploy automatically from main (production with manual approval).
- [ ] App approved on Google Play (closed testing first) and TestFlight, then public release.
- [ ] A pilot community uses the system for two weeks with no critical bugs.

**Instructions**

```text
PHASE 16 — Testing and release.
1. Flutter integration tests: register; create community; create group in
   it and assign admin; invite + accept; create duty with posts/shifts and
   weekly routine; weekly schedule; auto-fill; share; member sees duty and
   co-workers; routine task rotation and completion; sick request +
   approval and exclusion; joint duty with code between two groups of the
   same community; outsider rejected.
2. Dockerfile for the API, deployment manifests for a VPS or cloud with
   managed Postgres/Redis and S3; HTTPS reverse proxy; nightly backups;
   Sentry for API, Flutter and web; web hosted as static files behind CDN.
3. GitHub Actions: test -> build -> deploy staging on main; manual promotion
   to production; safe Prisma migrations; Android AAB and iOS builds with
   fastlane; Firebase project per environment.
4. App metadata: bundle ids, icons, splash (flutter_native_splash),
   permission texts (contacts, notifications, camera/photos) written for
   store review.
5. docs/RELEASE.md: Google Play and App Store checklists, data-safety
   answers (phone number, contact hashes, photos, push tokens).
6. Review account: a test phone number with a fixed OTP only in review
   builds.
```

**Finish:** run all tests, verify each criterion, update docs/PROGRESS.md, commit `phase 16: Testing, Deployment and Store Release`, then go to section 11.

---

# PART D — FINISHING

## 11. Definition of done for the whole project

The project is finished when ALL of the following are true:

1. Every phase 0–16 is marked Done in `docs/PROGRESS.md`, with verification notes.
2. All test suites pass: API unit + e2e (including the full visibility suite V-1 … V-6), Flutter unit/widget/integration tests on Android and iOS, web Vitest + Playwright.
3. These complete user journeys work end-to-end, run as automated integration tests:
   - a new user registers by phone, creates a community, creates two groups inside it and assigns an admin to each; each admin invites members who accept;
   - an admin creates leader roles; a scheduler creates a duty with posts, shifts and routines, builds a weekly schedule with auto-fill, edits it (swap, undo) and shares it; members see their duties and co-workers in My Duties;
   - a member reports sick; the Welfare leader approves; the member disappears from the next auto-fill and their slot is flagged for replacement;
   - a routine task rotates fairly among members and is completed from the phone (also offline, synced later);
   - two groups of the same community run a joint duty with a code; a group from another community is rejected; members see co-workers from the other group with rank and group name and never their phone numbers;
   - an outsider can find neither the community nor any group content;
   - an admin uses the React dashboard (QR login) to edit a schedule, and the change appears on the phone.
4. No `TODO` / `FIXME` remains without an entry in "Needs from human" or DECISIONS.md. `flutter analyze`, ESLint and `tsc` are clean. The `legacy/` folder is removed.
5. `README.md` explains setup and running for all three apps. `docs/RELEASE.md` explains store submission and production deployment. `docs/API.md` links the OpenAPI docs.
6. `docs/PROGRESS.md` ends with a **Final report**: what was built, test results, known limitations, and the final "Needs from human" list (accounts, keys, translations, store submission).

When all of this is true, post the final report in the chat. The project is complete.
