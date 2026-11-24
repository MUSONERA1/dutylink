# DutyLink — Phase Plan and Prompts

> **Backend change (applies to every prompt below):** the project now uses **Supabase only**. Where a prompt says
> NestJS endpoint/controller/guard, Prisma, Redis, BullMQ, Socket.IO or MinIO, build the Supabase equivalent
> from [SUPABASE.md](SUPABASE.md): SQL migrations + RLS + security-definer RPCs, Supabase Auth, Realtime,
> Storage, pg_cron and Edge Functions. Test with SQL/RLS tests in packages/db-tests instead of supertest.

# 10. Development Phases with Claude Code Prompts
Each phase has a goal, what gets built, acceptance criteria, and the exact prompt to paste. Estimated effort assumes one developer working with Claude Code.
| Phase | Name | Est. duration |
|---|---|---|
| 0 | Project setup and architecture | 2–3 days |
| 1 | Authentication, profile and contact discovery | 1 week |
| 2 | Groups, invitations and membership | 1 week |
| 3 | Leader roles and permissions | 3–4 days |
| 4 | Messaging (group and direct chat) | 1.5 weeks |
| 5 | Posts, shifts and routine (recurrence) engine | 1 week |
| 6 | Member status and request workflow | 4–5 days |
| 7 | Schedule board and manual scheduling | 1.5 weeks |
| 8 | Automatic fair-rotation scheduling | 1 week |
| 9 | Sharing, member duty views and notifications | 1 week |
| 10 | Scheduler insights and member statistics | 4–5 days |
| 11 | Swap requests, revisions and export | 4–5 days |
| 12 | Joint (cross-group) scheduling — optional | 1.5 weeks |
| 13 | Multi-level hierarchy (station → nation) | 1 week |
| 14 | Offline, localisation, security hardening | 1 week |
| 15 | Testing, deployment and app store release | 1–2 weeks |



## Phase 0 — Project Setup and Architecture
Goal: Create the monorepo, mobile app shell, backend, database and local environment so every later phase has a solid base.
### What gets built
- pnpm monorepo: apps/mobile (Expo + TypeScript), apps/api (NestJS), packages/shared (zod schemas, types).
- docker-compose with PostgreSQL, Redis and MinIO.
- Prisma set up with an initial User model and migrations.
- Health-check endpoint, config module reading .env, structured logging, global error handler.
- Mobile app with Expo Router tabs (Chats, My Duties, Groups, Settings) showing placeholder screens, theme, i18n setup.
- ESLint, Prettier, Jest in both apps; GitHub Actions CI running lint and tests.
- docs/SPEC.md containing Sections 3–9 of this document; README with run instructions.
### Acceptance criteria
- ☐ `docker compose up` starts the database, Redis and MinIO.
- ☐ `pnpm dev` starts the API and the Expo app; the app runs on an Android emulator and an iPhone simulator (or Expo Go).
- ☐ The app calls /health and shows "API connected".
- ☐ CI passes on a fresh clone.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 0 — Project setup. Read CLAUDE.md first.
1. Create a pnpm monorepo with apps/mobile, apps/api, packages/shared.
2. apps/mobile: Expo (latest stable SDK), TypeScript, Expo Router with 4 tabs:
   Chats, My Duties, Groups, Settings (placeholder screens). Add
   react-native-paper theme, i18next with an English file, TanStack Query,
   Zustand, and an API client that reads the API URL from app config.
3. apps/api: NestJS with ConfigModule (.env), Prisma (PostgreSQL), a
   GET /health endpoint, global validation and error filter, pino logging.
4. packages/shared: zod schemas and TypeScript types used by both apps.
5. docker-compose.yml with postgres, redis, minio. Add .env.example files.
6. ESLint + Prettier + Jest in both apps; GitHub Actions workflow for lint+test.
7. Mobile home shows "API connected" when /health returns ok.
8. Create docs/SPEC.md — I will paste the specification into it; leave a
   placeholder heading and tell me when to paste.
9. Write README.md with exact steps to run everything on Windows/macOS/Linux.
When finished, list how to verify each acceptance criterion.


## Phase 1 — Authentication, Profile and Contact Discovery
Goal: Users register and log in with their phone number like WhatsApp, set up a profile, and find which of their contacts are on DutyLink.
### What gets built
- OTP request/verify endpoints with Redis-stored codes, expiry and rate limits; SmsProvider interface with console (dev) and real provider.
- JWT access token + rotating refresh token; Device table with push token.
- Mobile onboarding: phone entry with country picker (default +250), OTP screen with auto-read where possible, profile setup (name, photo upload, about).
- Contact sync: read contacts with permission, normalise to E.164 (libphonenumber-js), hash (SHA-256 with server pepper), POST to /contacts/match, show "Contacts on DutyLink".
- Block/unblock users; delete account.
### Acceptance criteria
- ☐ A new user can register, close the app, reopen and stay logged in.
- ☐ Wrong or expired codes are rejected; the 6th code request in an hour is blocked.
- ☐ Two test users who have each other's numbers see each other in "Contacts on DutyLink"; a third user without the number cannot find them.
- ☐ No plain phone numbers from contacts are stored on the server.
- ☐ E2E tests cover all auth endpoints.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 1 — Authentication, profile, contact discovery. Read CLAUDE.md and
docs/SPEC.md sections 5.1 and 9 (Security, Privacy).
Backend:
- Prisma models User and Device (see SPEC section 6).
- POST /auth/otp/request {phone}: normalise to E.164, generate 6-digit code,
  store hashed in Redis for 5 min, max 5 requests/hour/number, send via
  SmsProvider (ConsoleSmsProvider logs the code in dev; TwilioSmsProvider or
  AfricasTalkingSmsProvider selected by env SMS_PROVIDER).
- POST /auth/otp/verify {phone, code, deviceInfo}: returns access JWT (15 min)
  and refresh token (30 days, rotating, stored hashed). POST /auth/refresh,
  POST /auth/logout.
- GET/PATCH /me (displayName, about, locale), POST /me/photo (MinIO upload).
- POST /contacts/match {hashes[]} -> returns users whose phoneHash matches.
  Hash = SHA-256(E.164 + server pepper). Never store the submitted hashes.
- POST /users/:id/block, DELETE /users/:id/block, DELETE /me (account delete).
Mobile:
- Onboarding flow: Welcome -> Phone (country picker default Rwanda +250) ->
  OTP (6 boxes, resend timer 60s) -> Profile setup -> Contacts permission.
- Store tokens in expo-secure-store; auto-refresh on 401.
- "New chat / Invite" contact picker listing contacts on DutyLink first.
- Register push token with the server (Expo Notifications).
Tests: unit tests for OTP and token logic, e2e tests for every endpoint.


## Phase 2 — Groups, Invitations and Membership
Goal: Users create groups, invite contacts who must accept, and owners manage membership.
### What gets built
- Group, GroupMember and Invitation models; group creation with name, photo, description, timezone.
- Invite contacts (multi-select) → invitations with push notification; Accept/Decline; 14-day expiry job.
- Invite link / QR code → join request → approval by Owner or leader.
- Remove member, leave group, transfer ownership.
- Group info screen with member list; Invitations inbox.
### Acceptance criteria
- ☐ User A creates a group and invites B and C; B accepts and appears as member; C declines and does not.
- ☐ A non-member cannot read group data through the API (403).
- ☐ Removed members lose access immediately.
- ☐ The Owner cannot leave without transferring ownership.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 2 — Groups, invitations, membership. Read docs/SPEC.md section 5.2.
Backend:
- Prisma: Group, GroupMember, Invitation (SPEC section 6). Default group
  timezone Africa/Kigali. Group.settings JSON with defaults: restHours 8,
  maxShiftsPerDay 1, maxShiftsPerWeek 6, announceOnly false.
- Endpoints: POST /groups, GET /groups (mine), GET/PATCH /groups/:id,
  POST /groups/:id/invitations {userIds[]}, GET /me/invitations,
  POST /invitations/:id/accept|decline, POST /groups/:id/invite-link
  (create/revoke token), POST /join/:token (creates join request),
  GET /groups/:id/join-requests, POST /join-requests/:id/approve|reject,
  DELETE /groups/:id/members/:memberId, POST /groups/:id/leave,
  POST /groups/:id/transfer-ownership {memberId}.
- A GroupGuard that loads membership and rejects non-members. For now only
  the Owner can invite/remove (roles come in Phase 3, design the guard so a
  permission check can be plugged in).
- BullMQ job that expires invitations after 14 days.
- Push notification on invitation and on join approval.
- AuditLog model and service; log every membership change.
Mobile:
- Groups tab: list of my groups, "Create group" flow, invitations badge.
- Group info: photo, name, description, members with role labels,
  "Invite contacts" (multi-select picker), "Invite link / QR", leave group.
- Invitations inbox with Accept/Decline.
Tests: e2e for every endpoint including permission failures.


## Phase 3 — Leader Roles and Permissions
Goal: The Owner defines leader roles with responsibilities, and every feature checks permissions on the server.
### What gets built
- Role model with name, rank and permissions[] (SPEC 4.3).
- Roles editor screen: create "Leader 1", "Leader 2"…, toggle responsibilities, assign to members.
- Permission guard decorator @RequirePermission('SCHEDULE') used across the API.
- GET /groups/:id/me/permissions so the app shows or hides features.
### Acceptance criteria
- ☐ A Leader with only HANDLE_REQUESTS cannot create posts (API returns 403) and the app hides that button.
- ☐ The Owner always has all permissions.
- ☐ Changing a role takes effect immediately for that member.
- ☐ Role changes appear in the audit log.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 3 — Leader roles and permissions. Read docs/SPEC.md section 4.
Backend:
- Prisma Role {groupId, name, rank, permissions: Permission[]} where
  Permission enum = MANAGE_MEMBERS, MANAGE_ROLES, MANAGE_POSTS, SCHEDULE,
  HANDLE_REQUESTS, VIEW_STATS, OVERSEE_SUBGROUPS, MANAGE_GROUP_SETTINGS.
  GroupMember.roleId nullable (null = plain member).
- CRUD /groups/:id/roles, PUT /groups/:id/members/:memberId/role.
- @RequirePermission(...) decorator + guard; Owner bypasses. Replace the
  Phase 2 owner-only checks with permission checks (MANAGE_MEMBERS).
- GET /groups/:id/me/permissions.
- Audit log for role create/update/delete/assign.
Mobile:
- Group info -> "Roles & responsibilities" (Owner / MANAGE_ROLES only):
  list roles ordered by rank, create/edit role with checkbox list of
  responsibilities in plain words (e.g. "Can build schedules"), assign role
  to a member from the member list.
- A usePermissions(groupId) hook; hide/disable actions the user cannot do.
Tests: a permission matrix test that checks each endpoint against each
permission (allowed and denied).


## Phase 4 — Messaging (Group and Direct Chat)
Goal: WhatsApp-style realtime chat inside groups and between individuals.
### What gets built
- Conversation, Message, MessageReceipt models; group conversation auto-created with each group.
- Socket.IO gateway with JWT auth, rooms per conversation, Redis adapter.
- Text and image messages, reply-to, typing indicator, delivered/read ticks, system messages.
- Offline queue and retry on the device; local cache of recent messages.
- Push notifications for messages when the app is in background; mute per chat.
- "Only leaders can send" group setting.
### Acceptance criteria
- ☐ Two phones exchange messages in under 1 second on the same network.
- ☐ Messages sent while offline are delivered when the network returns.
- ☐ Read ticks update correctly in group and direct chats.
- ☐ Removed members can no longer receive group messages.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 4 — Messaging. Read docs/SPEC.md section 5.3.
Backend:
- Prisma Conversation {type GROUP|DIRECT, groupId?}, ConversationMember,
  Message {type TEXT|IMAGE|SYSTEM, body, mediaUrl, replyToId, clientId
  (for idempotency)}, MessageReceipt {deliveredAt, readAt}.
- Create the GROUP conversation when a group is created; sync its members
  with group membership.
- REST: GET /conversations, GET /conversations/:id/messages?before=cursor,
  POST /conversations/direct {userId}, POST /conversations/:id/media.
- Socket.IO gateway (JWT in handshake, Redis adapter): events
  message:send (ack with server id), message:new, message:delivered,
  message:read, typing:start/stop.
- SystemMessageService used later by scheduling ("Schedule shared", etc.).
- Push notification via BullMQ when recipient is offline; respect mute.
- Enforce group setting announceOnly (only Owner/leaders may send).
Mobile:
- Chats tab: conversation list with last message, unread count, time.
- Chat screen: bubbles, ticks (sent/delivered/read), reply, image picker,
  typing indicator, system messages centred and grey.
- Local persistence of recent messages (expo-sqlite) and an outgoing queue
  that retries with the same clientId.
Tests: gateway tests for send/ack/receipts; permission tests.


## Phase 5 — Posts, Shifts and Routine Engine
Goal: Leaders create posts with shifts, manpower and any recurrence routine, and can enable or disable them.
### What gets built
- Post and Shift models; RRULE-based routine with start/end dates and excluded dates.
- Server RecurrenceService: "which posts/shifts are active on date X" and "next N dates".
- Mobile routine editor that builds RRULEs from simple controls, plain-language summary and next-10-dates preview.
- Shift editor with start/end times (midnight crossing) and manpower.
- Enable/disable post; restrictions by member list or qualification tags.
### Acceptance criteria
- ☐ All routines in SPEC 6.1 can be created in the app and the preview dates are correct.
- ☐ "Every Tuesday of every 3rd week" starting 1 Dec 2026 shows 1 Dec, 22 Dec, 12 Jan… (adjusted for the first Tuesday on/after the start).
- ☐ A 22:00–06:00 shift is stored and displayed correctly.
- ☐ Disabled posts are not returned by the "active on date" query.
- ☐ Recurrence unit tests cover every routine type and timezone edge cases.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 5 — Posts, shifts, routines. Read docs/SPEC.md sections 5.4 and 6.1.
Backend:
- Prisma Post {groupId, name, description, location, enabled, rrule,
  startDate, endDate?, exDates[], restriction JSON {memberIds[], tags[]}} and
  Shift {postId, name, order, startTime "HH:mm", endTime "HH:mm",
  crossesMidnight (computed), manpower >= 1, rruleOverride?}.
  GroupMember.qualificationTags string[].
- CRUD /groups/:id/posts and /posts/:id/shifts (permission MANAGE_POSTS),
  PATCH /posts/:id/enabled, PATCH /shifts/:id/manpower.
- RecurrenceService using the rrule package, in the group timezone:
  isActive(post|shift, date), activeSlots(groupId, fromDate, toDate) ->
  list of {post, shift, date, startsAtUtc, endsAtUtc, manpower},
  nextDates(rule, n). Respect startDate, endDate, exDates, enabled.
- GET /posts/:id/preview?count=10.
Mobile:
- Posts list (filter enabled/disabled, toggle switch per post).
- Post editor with shifts section (add shift: name, start, end, manpower
  stepper) and "Routine" section.
- Routine editor: Repeat [Daily | Weekly | Monthly | Every N days],
  Interval ("every 3 weeks"), weekday chips (multi-select), monthly mode
  (on day numbers / on the first|second|third|fourth|last <weekday>),
  start date, optional end date, excluded dates. Build RRULE in
  packages/shared; show plain-language summary and next 10 dates.
- Restrictions: "Everyone" / "Selected members" / "Members with tag".
Tests: exhaustive RecurrenceService unit tests (each SPEC 6.1 example,
interval anchoring, month-end, DST-free timezone, midnight-crossing shifts).


## Phase 6 — Member Status and Request Workflow
Goal: Members report sickness or request breaks; responsible leaders approve; the system knows who is unavailable when.
### What gets built
- AvailabilityRequest model and endpoints; attachments for medical notes.
- Requests inbox for leaders with HANDLE_REQUESTS; approve/reject with comment.
- AvailabilityService.isAvailable(member, from, to) used by scheduling.
- Automatic return to Normal at period end (scheduled job); "I am back" flow.
- Notifications to leaders on new requests and to members on decisions.
### Acceptance criteria
- ☐ A member requests a break 25–27 Nov; a Welfare leader approves; isAvailable returns false for those dates.
- ☐ A leader without HANDLE_REQUESTS cannot approve.
- ☐ Status returns to Normal automatically after the end date.
- ☐ Medical attachments are visible only to the member and request handlers.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 6 — Member status and requests. Read docs/SPEC.md section 5.7.
Backend:
- Prisma AvailabilityRequest {groupId, memberId, type SICK|BREAK|LEAVE,
  from, to, note, attachmentUrl?, status PENDING|APPROVED|REJECTED|ENDED,
  decidedById, decidedAt, comment}.
- POST /groups/:id/requests (member, for self), GET /groups/:id/requests
  (HANDLE_REQUESTS sees all; member sees own), POST /requests/:id/approve,
  POST /requests/:id/reject, POST /requests/:id/end-early (member asks,
  leader confirms).
- AvailabilityService: isAvailable(memberId, fromUtc, toUtc) and
  statusOn(memberId, date) -> NORMAL | SICK | BREAK | LEAVE | PENDING_*.
- BullMQ daily job: set ENDED when period passes; notify member.
- Emit event "availability.changed" (scheduling will listen in Phase 7 to
  flag affected slots as Needs replacement).
- Notifications to all HANDLE_REQUESTS leaders and to the member.
Mobile:
- "My Status" screen: current status card, buttons "I am sick",
  "Request a break", "I am back"; history list.
- Leaders: Requests inbox with tabs Pending / Decided, detail screen with
  Approve / Reject + comment, and a shortcut to chat with the member.
Tests: unit tests for AvailabilityService, e2e for permissions.


## Phase 7 — Schedule Board and Manual Scheduling
Goal: Schedulers create daily or weekly schedules, see every post and shift slot, and assign members by hand with full conflict information.
### What gets built
- Schedule, ScheduleSlot and Assignment models; slot generation from active posts/shifts for the period.
- Candidate service returning each member's state for a slot (Available, Already assigned, Unavailable, Rest-rule, Not eligible).
- Board UI with color-coded slots, member picker, swap, remove, lock, undo/redo, save draft.
- Over-assign with warning; unavailable override with reason (audited).
- Draft editing lock (one editor at a time).
- Listener that flags slots "Needs replacement" when availability changes.
### Acceptance criteria
- ☐ Creating a weekly schedule produces exactly the slots implied by posts, shifts, manpower and routines.
- ☐ The picker correctly shows already-assigned and sick members.
- ☐ Over-assigning shows a warning and is marked on the board.
- ☐ Undo/redo works for at least 50 steps; saving and reopening restores the draft exactly.
- ☐ A second scheduler sees "being edited by X" and cannot edit at the same time.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 7 — Schedule board and manual scheduling. Read docs/SPEC.md 5.5.
Backend:
- Prisma Schedule {groupId, periodType DAILY|WEEKLY, startDate, endDate,
  status DRAFT|SHARED|ARCHIVED, revision, seed, lockedById, lockedAt},
  ScheduleSlot {scheduleId, postId, shiftId, date, startsAtUtc, endsAtUtc,
  slotIndex}, Assignment {slotId, memberId, source AUTO|MANUAL|SWAP,
  locked, overAssigned, overrideReason?}.
- POST /groups/:id/schedules {periodType, startDate}: generate slots using
  RecurrenceService.activeSlots (one slot per manpower unit). SCHEDULE only.
- GET /schedules/:id (board data grouped by post -> shift -> date).
- GET /slots/:id/candidates: every active member with state AVAILABLE |
  ASSIGNED_ELSEWHERE (with details) | UNAVAILABLE (sick/break) |
  REST_VIOLATION | MAX_SHIFTS | NOT_ELIGIBLE | PENDING_REQUEST, plus
  quick stats (duties this week/month, last duty).
- PUT /schedules/:id/assignments: apply a batch of operations
  (assign, remove, swap, lock, unlock) atomically; validate hard rules;
  allow ASSIGNED_ELSEWHERE only with overAssign=true; allow UNAVAILABLE only
  with overrideReason; return the updated board and warnings.
- POST /schedules/:id/lock and /unlock (auto-expire after 15 min idle).
- Listen to "availability.changed": mark affected assignments in DRAFT and
  SHARED schedules as needsReplacement and notify schedulers.
- Audit log every operation.
Mobile (leaders with SCHEDULE):
- Schedules list (Drafts / Shared / Archived) and "New schedule" (Daily or
  Weekly + start date).
- Board: sticky post/shift column, day columns scroll horizontally (weekly)
  or single column (daily); slots show avatars; colors green filled, grey
  empty, orange warning, red needs replacement; icons + labels too.
- Tap slot -> member picker grouped by state with search; warning dialog
  for over-assign; reason dialog for unavailable override.
- Select two slots -> Swap. Long-press -> Remove / Lock.
- Undo/redo stack (>= 50 ops) kept on the client, sent to server in batches;
  "Save draft" button; unsaved-changes guard.
Tests: slot generation tests, candidate state tests, batch operation tests.


## Phase 8 — Automatic Fair-Rotation Scheduling
Goal: One tap fills the schedule fairly, following the rotation rule and every hard rule, and the scheduler can still edit the result.
### What gets built
- SchedulingEngine as a pure, fully unit-tested module (no database access inside).
- RotationCounter model and recalculation on share.
- Auto-fill endpoint with options (all, selected posts, selected days, only empty slots, keep locked).
- Result summary: filled count, unfilled slots with reasons, warnings.
- Mobile "Auto-fill" button with options sheet and result summary; results editable with Phase 7 tools and undoable.
### Acceptance criteria
- ☐ All engine tests in SPEC 7.4 pass.
- ☐ With 5 members and 1 post over 10 days, each member serves twice and nobody serves a second time before all have served once.
- ☐ Sick/break members are never auto-assigned.
- ☐ Locked and manual assignments survive re-running auto-fill.
- ☐ A large group (500 members, 50 posts × 3 shifts × 7 days) fills in under 3 seconds.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 8 — Automatic scheduling. Read docs/SPEC.md section 7 carefully.
Backend:
- Create packages/shared or apps/api/src/scheduling/engine as a PURE module:
  input = { slots, members (with eligibility, tags), availability windows,
  existing assignments (locked/manual), rotation state per post,
  workload counters (week/month), last duty times, group rules (restHours,
  maxShiftsPerDay, maxShiftsPerWeek), seed, options };
  output = { assignments, unfilled: [{slotId, reason}], warnings }.
- Implement exactly the greedy scoring algorithm in SPEC 7.2: hardest-slot
  first, hard rules filter, score = rotationTier*1000 + week*50 + month*10
  + consecutiveDay*30 - hoursSinceLastDuty*0.1, lowest wins, seeded
  tie-break, update counters after each pick, roll the post cycle when all
  eligible members have served. Put weights in a config object.
- Prisma RotationCounter {groupId, postId, memberId, cycleNumber,
  servedInCycle, lastServedAt}. Recalculate from SHARED schedules only.
- POST /schedules/:id/auto-fill {postIds?, dates?, onlyEmpty=true}:
  loads data, runs engine, applies result as one batch (so the client can
  undo it as one step), returns board + summary.
- Write ALL tests listed in SPEC 7.4 plus property-style tests with random
  groups checking that hard rules are never broken. Add a benchmark test.
Mobile:
- "Auto-fill" button on the board -> options sheet (whole schedule /
  selected posts / selected days; keep existing assignments).
- Result summary sheet: X slots filled, Y unfilled (tap to see reasons,
  e.g. "Not enough available members for Main Gate, Shift 3, Tue").
- Auto-filled assignments marked with a small "auto" icon; one undo step
  reverts the whole auto-fill.


## Phase 9 — Sharing, Member Duty Views and Notifications
Goal: Schedulers publish schedules to the group, and members see their duties, co-workers and all shared schedules.
### What gets built
- Share flow with pre-share checks (unfilled, over-assigned, rest warnings).
- Status SHARED, system message in group chat, push to each assigned member.
- Member "My Duties" screen with co-workers; calendar view; group schedules viewer by day/post/member.
- Reminder jobs (evening before and 1 hour before, configurable).
### Acceptance criteria
- ☐ After sharing, every group member can see the schedule; drafts remain hidden from members.
- ☐ Each assigned member gets one push notification describing their duty.
- ☐ My Duties shows the right post, shift time and co-workers for each duty.
- ☐ Reminders arrive at the correct local time (group timezone).
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 9 — Sharing and member views. Read docs/SPEC.md 5.5 (FR-32..34)
and 5.8.
Backend:
- GET /schedules/:id/pre-share-check -> unfilled, overAssigned,
  restViolations, needsReplacement.
- POST /schedules/:id/share: status SHARED, sharedAt, update
  RotationCounter, post system message "Schedule for <period> shared by
  <name>" in the group chat, push to each assigned member ("You are on
  Main Gate, Shift 2, Tue 24 Nov 14:00-22:00").
- Members may read SHARED schedules only: GET /groups/:id/schedules?
  status=SHARED, GET /schedules/:id (filtered by role).
- GET /me/duties?from&to across all my groups: post, shift, times, group,
  co-workers (other members on the same slot group = same post+shift+date).
- BullMQ reminder jobs (default 20:00 the day before and 1 hour before,
  user-configurable in settings), cancelled if the assignment changes.
Mobile:
- Share button with pre-share check dialog listing problems and "Share
  anyway" / "Fix first".
- My Duties tab: "Today" card with countdown, upcoming list, co-worker
  avatars (tap -> profile / chat), empty state "No duty today".
- Calendar view (week/month) of my duties.
- Group -> Schedules: shared schedules list; viewer with segmented control
  By day / By post / By member; highlight my own duties.
- Notification settings for reminders.


## Phase 10 — Scheduler Insights and Member Statistics
Goal: Schedulers see who is not scheduled and each member's history to make fair decisions.
### What gets built
- "Not scheduled" panel on the board for the current period.
- Member statistics endpoint and profile screen (times scheduled / not scheduled, per post, hours, last duty, current status).
- Date range filters; members can see their own statistics.
### Acceptance criteria
- ☐ The Not-scheduled panel lists exactly the active members with no assignment in the period, with their availability.
- ☐ Statistics numbers match a manual count from test data.
- ☐ A member without VIEW_STATS cannot see other members' statistics.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 10 — Insights and statistics. Read docs/SPEC.md 5.6.
Backend:
- GET /schedules/:id/unscheduled -> active members with no assignment in the
  schedule period, each with status (normal/sick/break/pending), last duty,
  duties this month.
- GET /groups/:id/members/:memberId/stats?from&to -> timesScheduled,
  timesNotScheduled (days covered by SHARED schedules where member was
  available but had no duty), hours, perPost [{post, count}], lastDutyAt,
  lastPost, currentStatus. Permission VIEW_STATS, or self.
- Efficient SQL (indexes on Assignment(memberId), ScheduleSlot(date)); add
  a materialised daily stats table if queries exceed 300 ms with seed data.
- Seed script generating a realistic large group for testing.
Mobile:
- Board side panel / bottom sheet "Not scheduled (N)"; tap a member to
  assign them to a selected empty slot.
- Member profile: header with status badge, stat cards, per-post bar list,
  recent duties list, range filter (week / month / 3 months / custom).
- Member picker (Phase 7) shows mini-stats to help choose.
Tests: stats correctness tests on fixed fixtures.


## Phase 11 — Swap Requests, Revisions and Export
Goal: Members can request swaps, shared schedules can be revised safely, and schedules can be exported for notice boards.
### What gets built
- SwapRequest flow: member → co-member accepts → scheduler approves → schedule updated.
- Revisions when editing a shared schedule; notify only affected members; revision history viewer.
- Export schedule to PDF / image and share via the phone share sheet.
### Acceptance criteria
- ☐ A swap completes end-to-end and both members see their new duties.
- ☐ Editing a shared schedule creates revision 2; only changed members are notified; revision 1 is still viewable.
- ☐ Exported PDF is readable on A4 and lists all posts, shifts and names.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 11 — Swaps, revisions, export. Read docs/SPEC.md FR-33, FR-44, FR-50.
Backend:
- Prisma SwapRequest {assignmentId, requesterId, targetMemberId,
  targetAssignmentId?, targetAccepted, status PENDING_TARGET|
  PENDING_APPROVAL|APPROVED|REJECTED|CANCELLED, decidedById}.
- Endpoints to create, accept (target), approve/reject (SCHEDULE or
  HANDLE_REQUESTS), cancel. On approval run hard-rule validation, apply as
  source SWAP, notify both.
- Editing a SHARED schedule: copy-on-write into revision N+1 (keep old
  revision read-only), diff old vs new, notify only affected members,
  system message "Schedule updated (revision N+1)". GET /schedules/:id/
  revisions and GET /schedules/:id/revisions/:n.
- GET /schedules/:id/export.pdf (server-side PDF, A4 landscape, group
  name, period, table posts x days, names per slot, generated time).
Mobile:
- On a duty in My Duties: "Request swap" -> pick co-member -> note.
- Swap requests in the Requests inbox for both target and approvers.
- Revision history on the schedule viewer; "Changed" badges on slots.
- Export / Share button (PDF via share sheet; image via view-shot).


## Phase 12 — Joint (Cross-Group) Scheduling — Optional
Goal: Schedulers from two or more groups staff the same posts and shifts together. Each group provides its quota of manpower, and each group shares the finished joint schedule with its own members.
### What gets built
- JointSchedule, JointParticipant, JointQuota models; Schedule.kind = JOINT; ScheduleSlot.contributingGroupId; GroupMember.rankTitle.
- Shared joint code: generated for every joint schedule; other groups' schedulers join by entering the same code (preview, choose group, join); regenerate, expiry and optional host approval.
- Contribution plan editor (quota grid) with validation that quotas add up to manpower; quota change proposals.
- Joint board: each scheduler edits only their own group's slots (manual + auto-fill using their own members and rotation); other groups shown read-only with group badges.
- Cross-schedule conflict checks (group schedules + all joint schedules).
- Ready → Finalize → each group shares to its own group; revisions and targeted notifications.
- Member views showing other groups' members with photo, name, rank, role and group name (no phone numbers); optional cross-group direct messages; schedulers' coordination chat.
### Acceptance criteria
- ☐ Group 1 creates a joint schedule and gets a code; Groups 2 and 3 join by typing the same code; a wrong, expired or regenerated code is rejected.
- ☐ Groups 1, 2 and 3 share a joint schedule where Main Gate Shift 1 (3 people) gets 1 person from each group; each scheduler can fill only their own slot.
- ☐ The API rejects a scheduler from Group 2 who tries to assign a member to a Group 1 slot (403), or tries to assign someone who is not in Group 2.
- ☐ Auto-fill for Group 2 uses only Group 2 members and skips Group 2 members who are sick or on break.
- ☐ A member who belongs to both Group 1 and Group 2 cannot be double-booked without the over-assign warning.
- ☐ After Group 1 shares the schedule, Group 1 members see Group 2 and Group 3 co-workers with rank and group name, and never their phone numbers. Group 3 members see nothing until Group 3 shares it.
- ☐ With joint scheduling disabled in group settings, the group cannot create or join joint schedules.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 12 — Joint (cross-group) scheduling. Read docs/SPEC.md section 5.9
and the joint tables in section 6. Reuse Phases 7-9 code; do not duplicate
the board, picker or engine — extend them.
Backend:
- Prisma: Schedule.kind GROUP|JOINT; JointSchedule {name, hostGroupId,
  scheduleId, joinCode, codeExpiresAt?, requireApproval,
  status SETUP|FILLING|FINALIZED|ARCHIVED,
  finalizedAt, coordinationConversationId}; JointParticipant {groupId,
  joinedById, status PENDING_APPROVAL|JOINED|REJECTED|LEFT, ready,
  sharedToGroupAt}; JointQuota {postId, shiftId, date?, groupId, count};
  QuotaChangeRequest; Post.jointScheduleId?; ScheduleSlot.
  contributingGroupId; GroupMember.rankTitle; group settings
  allowJointScheduling (default false) and allowCrossGroupMessages.
- New permission JOINT_SCHEDULE.
- Endpoints: POST /joint-schedules (host group, name, periodType,
  startDate) -> generates a unique joinCode (format AAA-9999, alphabet
  without O/0/I/1, stored uppercase, unique among active schedules);
  attach posts (existing host posts or create joint posts);
  POST /joint-schedules/:id/code/regenerate, PATCH .../code {expiresAt,
  requireApproval} (host only);
  GET /joint-codes/:code/preview (name, host group, dates, posts count,
  joined groups; only for users with JOINT_SCHEDULE somewhere);
  POST /joint-codes/:code/join {groupId} (caller must have JOINT_SCHEDULE
  in that group; group not already joined; code active, not expired, not
  finalized; if requireApproval -> PENDING_APPROVAL for the host);
  rate limit: 10 failed code lookups per user per hour;
  PUT /joint-schedules/:id/quotas (host only; validate sum per post-shift-
  date == manpower), POST /quotas/:id/change-requests + approve/reject,
  POST /joint-schedules/:id/generate-slots (one slot per quota unit, with
  contributingGroupId), POST /joint-schedules/:id/ready {groupId},
  POST /joint-schedules/:id/finalize (host), /reopen (host, new revision),
  POST /joint-schedules/:id/share {groupId}, POST /joint-schedules/:id/leave.
- Authorisation rule for every assignment operation on a JOINT schedule:
  the slot's contributingGroupId must be a group where the caller has
  JOINT_SCHEDULE, and the assigned member must be an ACTIVE member of that
  same group. Read access: participants' schedulers always; members only
  after their own group shared it.
- Extend auto-fill: POST /joint-schedules/:id/auto-fill {groupId} runs the
  existing engine on that group's slots only, with that group's members,
  availability, rest rules and rotation counters (rotation per joint post
  per group).
- Extend the candidates/conflict service so a member's busy times include
  ALL their assignments in any group schedule and any joint schedule.
- Public member card for joint views: {displayName, photoUrl, rankTitle,
  roleName, groupName, groupId} — never phone numbers.
- Create a coordination GROUP-type conversation for participating
  schedulers; sync it when participants change.
- Availability change after share: notify only the contributing group's
  schedulers; on re-finalize, notify affected members in every group that
  shared it. Audit log everything, including the actor's group.
Mobile:
- Group settings: "Allow joint scheduling", "Allow cross-group messages".
- Member editor: Rank / title field.
- Group info screen: "Joint scheduling" card with "Create & get code"
  and "Join with code", plus active joint schedules with their codes.
- Create flow: name, period, posts -> shows the code large with Copy and
  Share buttons (also shown on the quota screen).
- Join with code screen: code boxes (auto-uppercase, auto-dash), preview
  card after a valid code, "Join as which of your groups?" radio list
  (only groups where I have JOINT_SCHEDULE), Join button.
- Quota grid: rows post+shift (with manpower), one column per group,
  steppers, live check "3 of 3 assigned to groups"; partners see a
  "Propose change" button.
- Joint board: reuse the Phase 7 board; each slot shows a colored group
  badge; slots of other groups are read-only; "Auto-fill my group" button;
  participants panel with Ready status; host sees Finalize; after
  finalization each scheduler sees "Share to <my group>".
- Member viewer and My Duties: co-workers from other groups show photo,
  "Rank Name", role and group badge; tap -> card with Message button
  only if both groups allow cross-group messages.
Tests: e2e scenario with 3 groups joining by the same code, covering all
acceptance criteria, wrong/expired/regenerated codes, double join, the
403 cases and phone-number privacy.


## Phase 13 — Multi-Level Hierarchy (Station → Nation)
Goal: Groups can be linked into a hierarchy so higher levels can oversee lower levels.
### What gets built
- parentGroupId on Group with a link request/approval flow between owners.
- OVERSEE_SUBGROUPS permission: view child groups' shared schedules, coverage and statistics (read-only).
- Hierarchy screen (tree) and a coverage dashboard (filled vs required slots per child group).
### Acceptance criteria
- ☐ A national group can see, but not edit, the shared schedules of a station group two levels below.
- ☐ Linking requires approval from both owners and can be removed by either.
- ☐ No cycles are possible in the hierarchy.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 13 — Hierarchy. Read docs/SPEC.md FR-12 and permission
OVERSEE_SUBGROUPS.
Backend:
- Group.parentGroupId; GroupLinkRequest {childGroupId, parentGroupId,
  status}. Approval by both owners. Prevent cycles (walk ancestors).
- Helper descendantsOf(groupId) using a recursive CTE.
- Read-only endpoints for overseers: GET /groups/:id/subgroups (tree),
  GET /groups/:id/subgroups/coverage?date -> per child group: required
  slots, filled, unfilled, members unavailable. Access allowed if the user
  has OVERSEE_SUBGROUPS in any ancestor group.
- Overseers can read SHARED schedules of descendants; never drafts; never
  write.
Mobile:
- Group info -> "Organisation structure": tree view, link to parent
  request, approve child requests.
- Coverage dashboard for overseers: list of sub-groups with filled/required
  progress bars for a chosen date; tap -> read-only schedule viewer.
Tests: cycle prevention, access through 1 and 2 levels, no write access.


## Phase 14 — Offline, Localisation and Security Hardening
Goal: The app is robust in the field, translated, and secure enough for sensitive organisations.
### What gets built
- Offline cache of My Duties, shared schedules and recent chats with "last updated" indicator.
- Kinyarwanda and French translation files; language switch; group-timezone date formatting.
- Security review: rate limits, input validation, permission tests, dependency audit, jailbreak/root warning (optional), screenshot protection option for schedules (optional).
- Accessibility pass (font scaling, labels, touch targets).
### Acceptance criteria
- ☐ In airplane mode a member can open My Duties and the latest shared schedule.
- ☐ Switching language changes every screen with no untranslated strings (checked by a script).
- ☐ No high/critical findings in `pnpm audit`; permission matrix test passes.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 14 — Offline, localisation, security. Read docs/SPEC.md section 9.
1. Offline: persist TanStack Query cache (My Duties, shared schedules,
   group list) with AsyncStorage/SQLite; show "Offline - last updated
   <time>" banner; block schedule editing offline with a clear message.
2. i18n: extract all strings; add rw (Kinyarwanda) and fr files (mark
   machine-translated strings for human review); language picker in
   Settings; a script that fails CI if a key is missing in any language.
3. Security: review every controller for @RequirePermission or ownership
   checks and list any gaps; add helmet, CORS rules, request size limits,
   rate limits on all auth and contact endpoints; run pnpm audit and fix;
   ensure no secrets in the repo; add optional group setting "Hide
   schedules in screenshots" (expo-screen-capture).
4. Accessibility: accessibilityLabel on all icons/buttons, support large
   fonts on the board, 44pt targets.
Report what you changed and anything that still needs a human decision.


## Phase 15 — Testing, Deployment and App Store Release
Goal: Ship a stable version to real users on Google Play and the Apple App Store.
### What gets built
- End-to-end mobile tests (Maestro) for key flows: register, create group, invite/accept, create post, auto-fill, share, member sees duty, sick request.
- Production infrastructure: containerised API, managed PostgreSQL and Redis, object storage, HTTPS domain, backups, monitoring (Sentry) and logs.
- EAS Build and EAS Submit for Android and iOS; app icons, splash, store listings, privacy policy, terms.
- Pilot with one real group, collect feedback, fix issues.
### Acceptance criteria
- ☐ All Maestro flows pass on Android and iOS builds.
- ☐ Staging and production environments run with automatic deployments from main.
- ☐ The app is approved on Google Play (internal/closed testing first) and TestFlight, then public release.
- ☐ A pilot group uses the app for two weeks with no critical bugs.
PROMPT FOR CLAUDE CODE (copy everything in the box)
PHASE 15 — Testing and release.
1. Add Maestro e2e flows in apps/mobile/e2e for: register, create group,
   invite + accept, create post with weekly routine, new weekly schedule,
   auto-fill, share, member sees duty + co-workers, sick request + approval
   and exclusion from next auto-fill, joint schedule between two groups
   (invite, quotas, each group fills, finalize, share, member sees other
   group's co-workers with rank and group name).
2. Dockerfile for the API (multi-stage), production docker-compose or
   deployment manifests; document how to deploy to a VPS or a cloud
   provider with managed Postgres/Redis and S3 storage; HTTPS via a reverse
   proxy; nightly database backups; Sentry for API and mobile.
3. GitHub Actions: test -> build -> deploy to staging on main; manual
   promotion to production; run Prisma migrations safely.
4. Configure EAS (eas.json) with development, preview and production
   profiles; app.json bundle ids, icons, splash, permissions texts
   (contacts, notifications, camera/photos) written clearly for store
   review; OTA updates via EAS Update.
5. Write docs/RELEASE.md: step-by-step Google Play and App Store
   submission checklist, privacy policy and data-safety answers (we use
   phone number, contacts hashes, photos, push tokens).
6. Create a demo/review account flow for Apple and Google reviewers
   (a test phone number with a fixed OTP enabled only in review builds).


# 11. Risks and Recommendations
| Risk | Mitigation |
|---|---|
| SMS costs and delivery in some regions | Use a local provider (e.g. Africa's Talking for Rwanda/East Africa) behind the SmsProvider interface; rate-limit OTP. |
| Sensitive data (military/security use) | Host in a trusted location, enable screenshot protection option, audit logs, strong access control; consider a security review before national-level use. |
| Weekly board is hard to use on small phones | Offer the day-by-day pager and the "By post" view; test early with real schedulers. |
| Fairness disputes | Show statistics openly, keep audit logs, keep scoring weights configurable. |
| Scope is large | Phases 0–9 form a usable first version (MVP). Phases 10–15 can follow after a pilot. |
| App store review (contacts permission) | Explain clearly why contacts are used; app works without contacts permission (manual number entry for invites). |


## 11.1 Suggested MVP cut
