# DutyLink — Specification (Sections 3–9)

> The backend is Supabase, not NestJS/Redis/BullMQ/Socket.IO as some wording below implies. See [SUPABASE.md](SUPABASE.md) for how each requirement is implemented. Functional requirements are unchanged.

# 3. System Overview
## 3.1 Purpose
DutyLink is a mobile application that combines WhatsApp-style group messaging with duty scheduling. It lets any organisation plan who covers which post, on which shift, on which day, share the schedule with everyone, and manage members' availability (sickness, breaks) in one place. It is designed to work at any level, from a single station up to national level.
## 3.2 Main capabilities
- Phone-number registration and contact-based discovery (like WhatsApp).
- Groups with invitations that the invited user must accept.
- Custom leader roles with configurable responsibilities (permissions).
- Group chat and direct chat between members and leaders.
- Posts with multiple shifts, manpower, and flexible recurrence routines.
- Manual, automatic and hybrid scheduling with swap, undo/redo, save and share.
- Fair rotation: nobody returns to the same post until every eligible member has served there.
- Member status workflow: Normal, Sick, Break request with leader approval.
- Scheduler insights: unscheduled members and per-member statistics.
- Multi-level hierarchy of groups (station → region → nation).
- Optional joint scheduling: several groups' schedulers staff the same posts together, each group providing its own share of manpower.
## 3.3 Assumptions made for open questions
These defaults were chosen where the requirements did not say. Change them here before you start if you want something different.
| Topic | Default chosen |
|---|---|
| Platform | One React Native (Expo) code base for Android and iPhone. |
| Discovery | Registered users are discoverable only by people who already have their phone number saved in contacts. No public search or user directory. |
| Group join | Adding someone sends an invitation; the person accepts or declines. The Owner can also share an invite link that needs Owner/Leader approval. |
| Post eligibility | By default every member can work every post. A post can optionally be restricted to selected members or to members with a given qualification tag. |
| Rest rules | Configurable per group: minimum rest hours between shifts (default 8) and maximum shifts per day (default 1) and per week (default 6). |
| Member-to-member swaps | Members may request a swap with a co-member; the Scheduler approves. Only the Scheduler edits schedules directly. |
| Offline | Members can view their duties and the latest shared schedules offline (cached). Editing schedules needs internet. |
| Languages | English first; translation-ready for Kinyarwanda and French. |
| Joint scheduling | Off by default; the group Owner turns it on. Other groups' members are shown with display name, photo, rank, role and group name, never their phone number. Members can message co-workers from other groups only if both groups allow cross-group messages. |
| Hierarchy | Groups can have a parent group. Leaders of a parent group with the "Oversee sub-groups" permission can view (not edit) child-group schedules. |



# 4. Users, Roles and Permissions
## 4.1 Actors
| Actor | Description |
|---|---|
| Registered user | Anyone with a verified phone number. Can create groups, accept invitations and chat. |
| Group Owner (Creator) | Created the group. Has every permission in that group. Can transfer ownership. There is always exactly one owner. |
| Leader | A member holding a leader role defined by the Owner (e.g. "Leader 1 – Scheduler", "Leader 2 – Welfare"). Has only the permissions given to that role. |
| Member | A normal member of the group. Sees own duties and shared schedules, reports status, chats. |


## 4.2 Leader roles
The Owner creates leader roles inside the group. Each role has: a name (e.g. "Leader 1"), a rank number (1 = highest, used for display order and for escalation), and a set of responsibilities (permissions). A member can hold at most one leader role per group. The Owner can change or remove roles at any time.
## 4.3 Permission list
| Permission key | What it allows |
|---|---|
| MANAGE_MEMBERS | Invite members, approve join requests, remove members. |
| MANAGE_ROLES | Create/edit leader roles and assign them (Owner only by default). |
| MANAGE_POSTS | Create, edit, enable/disable posts, shifts, manpower and routines. |
| SCHEDULE | Create, generate, edit, save and share schedules. |
| HANDLE_REQUESTS | Approve/reject sick reports, break requests and swap requests; talk to members about issues. |
| VIEW_STATS | See member statistics and unscheduled lists. |
| OVERSEE_SUBGROUPS | View schedules and stats of child groups in the hierarchy. |
| JOINT_SCHEDULE | Create joint schedules and get their code, join other groups' joint schedules with a code, and fill this group's quota in joint schedules. |
| MANAGE_GROUP_SETTINGS | Change group name, photo, timezone, rest rules (Owner only by default). |


## 4.4 Permission matrix (defaults)
| Action | Owner | Leader (with permission) | Member |
|---|---|---|---|
| Chat in group | Yes | Yes | Yes (unless group set to "leaders only") |
| Invite / remove members | Yes | MANAGE_MEMBERS | No |
| Create leader roles | Yes | MANAGE_ROLES | No |
| Create / edit / disable posts | Yes | MANAGE_POSTS | No |
| Build and share schedules | Yes | SCHEDULE | No |
| Approve sick / break / swap | Yes | HANDLE_REQUESTS | No |
| See member statistics | Yes | VIEW_STATS | Own stats only |
| See shared schedules | Yes | Yes | Yes |
| See draft schedules | Yes | SCHEDULE | No |
| Report own status / request break | Yes | Yes | Yes |



# 5. Functional Requirements
## 5.1 Registration, login and discovery
- FR-1: User enters phone number in international format (country picker, default +250 Rwanda) and receives a 6-digit SMS code valid for 5 minutes. Max 5 code requests per hour per number.
- FR-2: After verification, user sets display name and optional photo and "about" text.
- FR-3: Login on a new device repeats OTP. Sessions use a short-lived access token (15 min) and a refresh token (30 days) stored in the device secure store.
- FR-4: With the user's permission, the app reads phone contacts, normalises numbers to E.164, and sends only hashed numbers to the server to find which contacts are on DutyLink.
- FR-5: A user is visible only to people who have their number saved. Users can block others.
- FR-6: Users can delete their account (removes personal data; schedule history keeps an anonymised "Former member" entry).
## 5.2 Groups and membership
- FR-7: Any user can create a group (name, photo, description, timezone) and becomes its Owner.
- FR-8: Owner/leaders with MANAGE_MEMBERS pick contacts to invite. Each invitee gets a push notification and an invitation card; they Accept or Decline. Invitations expire after 14 days.
- FR-9: Optional invite link/QR code; people who use it create a join request that a leader approves.
- FR-10: Owner/leaders can remove members. A removed member is taken out of all future draft and shared schedules (the scheduler is warned to refill those slots).
- FR-11: Members can leave a group. The Owner must transfer ownership before leaving.
- FR-12: A group can optionally be linked to a parent group (requires approval from both groups' owners), forming a hierarchy.
## 5.3 Messaging
- FR-13: Group chat with text, images, replies, delivery and read ticks, typing indicator.
- FR-14: Direct (1-to-1) chat between members and leaders, and between any two users who are contacts.
- FR-15: System messages in the group chat: "Schedule for 24 Nov shared", "Ali joined", etc.
- FR-16: Push notifications for new messages (with mute options per chat).
- FR-17: Group setting: "Only leaders can send messages" (announcement mode).
## 5.4 Posts, shifts and routines
- FR-18: A post has a name, description, optional location, status (enabled/disabled) and one or more shifts.
- FR-19: Each shift has a name/number, start time, end time (may cross midnight) and required manpower (number of people). Manpower can be increased or reduced at any time; reductions apply to future schedules.
- FR-20: Each post has a routine (recurrence) saying on which days it is active. A shift may override the post routine if needed.
- FR-21: Supported routines: every day; selected weekdays (any combination); every N weeks on selected weekdays (e.g. every Tuesday of every 3rd week); monthly by date (e.g. the 1st and 15th); monthly by position (e.g. first Monday, last Friday); every N days; with optional start date, end date and excluded dates (holidays).
- FR-22: The routine editor shows a plain-language summary ("Every 3 weeks on Tuesday, starting 1 Dec 2026") and a preview of the next 10 active dates.
- FR-23: Optional restrictions: a post can be limited to selected members or to a qualification tag (e.g. "Armed", "Driver").
- FR-24: Disabling a post hides it from new schedules without deleting history.
## 5.5 Scheduling
- FR-25: The scheduler chooses a schedule type: Daily (one date) or Weekly (7 days starting on a chosen date).
- FR-26: The system builds the empty board: every enabled post × every shift active on each date, with the required number of empty slots.
- FR-27: Manual mode: tap a slot, pick a member. The picker shows each member's state: Available, Already assigned (with where/when), Unavailable (sick/break/leave), Rest-rule violation, Not eligible.
- FR-28: Over-assignment: the scheduler may still pick an already-assigned member after confirming a warning. Unavailable members (approved sick/break) cannot be picked unless the scheduler overrides with a reason that is written to the audit log.
- FR-29: Automatic mode: "Auto-fill" fills all empty slots (or only selected posts/days) using the fair rotation engine (Section 7).
- FR-30: Editing tools: swap two assignments (drag-and-drop or select two), replace, remove, clear slot, lock a slot (auto-fill keeps it), undo/redo (at least 50 steps), and re-run auto-fill for unlocked slots.
- FR-31: Save draft at any time. Drafts are visible only to people with SCHEDULE permission.
- FR-32: Share/Publish: the schedule becomes visible to all group members, a system message is posted in the group chat and each assigned member gets a push notification with their duty.
- FR-33: Editing after sharing creates a new revision; affected members are notified of their changes only. Previous revisions remain viewable.
- FR-34: Warnings before sharing: unfilled slots, over-assigned members, rest-rule violations.
- FR-35: Two schedulers cannot edit the same draft at the same time (draft lock with "being edited by X").
## 5.6 Scheduler insights
- FR-36: Panel "Not scheduled" lists every active member without any assignment in the current schedule period, with their availability status.
- FR-37: Tapping a member opens their profile with statistics: total times scheduled, times not scheduled (days in shared schedules where they had no duty while available), times per post, total hours, last duty date, last post, current status.
- FR-38: Statistics can be filtered: this week, this month, last 3 months, custom range.
## 5.7 Member status and requests
- FR-39: Member sets status: Normal, Sick (start date, expected end date, note, optional photo of medical note), or Break request (from–to, reason).
- FR-40: The request goes to leaders with HANDLE_REQUESTS (notification + request inbox). A leader approves or rejects with an optional comment; the member is notified.
- FR-41: While a request is pending the scheduler sees "Pending sick/break" on the member. Once approved the member is Unavailable for that period and the auto-fill engine skips them.
- FR-42: If an approved period overlaps existing (draft or shared) assignments, the scheduler is alerted and the slots are marked "Needs replacement".
- FR-43: When the period ends, the status returns to Normal automatically. Members can end sickness early ("I am back"), which a leader confirms.
- FR-44: Swap request: a member picks one of their duties and a co-member; the co-member accepts; then a scheduler approves; the schedule updates and both are notified.
## 5.8 Member interface
- FR-45: "My Duties" home: today's and upcoming duties with post, shift time, countdown and co-workers on the same post and shift (names, photos, tap to chat).
- FR-46: Calendar view of own duties (week/month).
- FR-47: "Group Schedules": all shared schedules, viewable by day, by post, or by member.
- FR-48: Reminders: push notification the evening before and 1 hour before a duty (configurable).
- FR-49: "My Status" screen to report Sick/Normal/Break and see request history.
- FR-50: Export/share a schedule as PDF or image (for printing on a notice board).
## 5.9 Joint (cross-group) scheduling — optional
Several groups (for example different units, stations or companies) can staff the same posts together. One group hosts the joint schedule. Each participating group provides part of the manpower and schedules only its own members.
### Example
| Post / shift (manpower) | Group 1 provides | Group 2 provides | Group 3 provides |
|---|---|---|---|
| Main Gate – Shift 1 (3 people) | 1 | 1 | 1 |
| Main Gate – Shift 2 (2 people) | 1 | 1 | 0 |
| Armory – Shift 1 (2 people) | 2 | 0 | 0 |
| Patrol – Shift 3 (4 people) | 0 | 2 | 2 |


### Requirements
- FR-51: Joint scheduling is off by default. The group Owner enables it in group settings. Only members with JOINT_SCHEDULE (or the Owner) can use it.
- FR-52: A scheduler creates a Joint Schedule as host: name (e.g. "Independence Day Security"), period type (Daily or Weekly), start date, and the host group.
- FR-53: Joint posts: the host selects posts from the host group or creates new posts just for the joint schedule. They have the same shifts, manpower, routines and enable/disable options as normal posts.
- FR-54: Joining with a shared code: when the host creates a joint schedule, the system generates a unique joint code (e.g. MRT-4827: 3 letters + 4 digits, without look-alike characters such as O/0 or I/1). The host shares it by copy, the phone share sheet or the coordination chat. A scheduler of another group taps "Join with code", enters the same code, sees a preview (name, host group, dates, posts, groups already joined), chooses which of their groups takes part, and joins. Two or more groups can join with the same code.
- FR-54a: Code rules: only users with JOINT_SCHEDULE (or the Owner) in at least one group can use a code; a group can join a given joint schedule only once; the host can regenerate the code (the old one stops working), set an expiry date, or require approval of each joining group; the code stops working when the schedule is finalized; at most 10 wrong code attempts per hour per user.
- FR-55: Contribution plan (quotas): for every post × shift, the host sets how many people each group provides (e.g. Group 1 gives 1 person to Post X Shift 1). The total must equal the shift's manpower. A quota can be the same for every day or set for specific days. Partners can propose changes to their quota; the host accepts or rejects them.
- FR-56: Each group's scheduler fills only their own group's quota slots, with their own members, using manual, automatic or hybrid scheduling and all the editing tools (swap, undo, lock…). Other groups' slots are visible but read-only.
- FR-57: Automatic filling of a group's quota uses that group's own members, availability (sick/break), rest rules and rotation history. The rotation rule applies per joint post within each group.
- FR-58: Conflict checks cover all of a member's duties: their own group schedules and every joint schedule. The picker shows "Already assigned in <schedule / group>". The over-assign rules are the same as in FR-28.
- FR-59: Each group marks its part "Ready". When all groups are ready and all slots are filled (or the host accepts the gaps), the host Finalizes the joint schedule. After that, edits need the host to reopen it, which creates a new revision.
- FR-60: After finalization, each scheduler shares the joint schedule to their own group, independently. Sharing posts a system message in that group's chat and notifies that group's assigned members.
- FR-61: Members of a group the joint schedule was shared to see the whole schedule: all posts, shifts and every assigned person with photo, display name, rank, role name and group name (e.g. "Sgt. Jean Bosco · Leader 2 · Group Kigali Station"). Phone numbers of other groups' members are never shown.
- FR-62: Rank: each group member can have a rank or title (e.g. "Sergeant", "Captain", "Supervisor"), set by the Owner or leaders with MANAGE_MEMBERS. It is shown next to the member's name everywhere schedules appear.
- FR-63: In My Duties, co-workers from other groups appear with a group badge and rank. Members can message them directly only if both groups allow cross-group messages. The message opens a normal direct chat without revealing phone numbers.
- FR-64: A coordination chat is created automatically for the schedulers of all participating groups in each joint schedule; each group that joins with the code is added to it.
- FR-65: If a member's sick/break is approved after the schedule is shared, only their own group's scheduler is asked to replace them within that group's quota. The new revision is sent to all participating groups, and only affected members are notified.
- FR-66: A group can leave a joint schedule before finalization. Its quota slots become unassigned, and the host is asked to redistribute them. After finalization, leaving needs the host's approval.
- FR-67: Joint duties count in each member's statistics (times scheduled, hours, per post), marked as "Joint". The host can see a per-group summary: quota given, slots filled, unfilled.

# 6. Data Model
Main database tables (Prisma models). All ids are UUIDs; all tables have createdAt and updatedAt.
| Table | Key fields |
|---|---|
| User | id, phoneE164 (unique), phoneHash, displayName, photoUrl, about, locale, deletedAt |
| Device | id, userId, pushToken, platform, lastSeenAt |
| Group | id, name, photoUrl, description, timezone, ownerId, parentGroupId?, settings (JSON: restHours, maxShiftsPerDay, maxShiftsPerWeek, announceOnly, allowJointScheduling, allowCrossGroupMessages) |
| GroupMember | id, groupId, userId, roleId?, rankTitle?, status (ACTIVE, REMOVED, LEFT), qualificationTags[], joinedAt |
| Invitation | id, groupId, invitedUserId?, invitedById, type (DIRECT, LINK_REQUEST), status (PENDING, ACCEPTED, DECLINED, EXPIRED, APPROVED, REJECTED), expiresAt |
| Role | id, groupId, name, rank, permissions[] |
| Conversation | id, type (GROUP, DIRECT), groupId? |
| Message | id, conversationId, senderId?, type (TEXT, IMAGE, SYSTEM), body, mediaUrl, replyToId, createdAt |
| MessageReceipt | messageId, userId, deliveredAt, readAt |
| Post | id, groupId, name, description, location, enabled, rrule, startDate, endDate?, exDates[], restriction (JSON: memberIds[], tags[]) |
| Shift | id, postId, name, order, startTime (HH:mm), endTime (HH:mm), crossesMidnight, manpower, rruleOverride? |
| Schedule | id, groupId, periodType (DAILY, WEEKLY), startDate, endDate, status (DRAFT, SHARED, ARCHIVED), revision, lockedById?, lockedAt?, sharedAt |
| ScheduleSlot | id, scheduleId, postId, shiftId, date, startsAtUtc, endsAtUtc, slotIndex |
| Assignment | id, slotId, memberId, source (AUTO, MANUAL, SWAP), locked, overAssigned, overrideReason? |
| AvailabilityRequest | id, groupId, memberId, type (SICK, BREAK, LEAVE), from, to, note, attachmentUrl, status (PENDING, APPROVED, REJECTED, ENDED), decidedById, decidedAt, comment |
| SwapRequest | id, assignmentId, requesterId, targetMemberId, targetAccepted, status, decidedById |
| RotationCounter | groupId, postId, memberId, cycleNumber, servedInCycle (bool), lastServedAt |
| JointSchedule | id, name, hostGroupId, scheduleId (the Schedule row with kind = JOINT), joinCode (unique, e.g. MRT-4827), codeExpiresAt?, requireApproval, status (SETUP, FILLING, FINALIZED, ARCHIVED), finalizedAt, coordinationConversationId |
| JointParticipant | id, jointScheduleId, groupId, joinedById, status (PENDING_APPROVAL, JOINED, REJECTED, LEFT), ready (bool), sharedToGroupAt? |
| JointQuota | id, jointScheduleId, postId, shiftId, date? (null = every day), groupId, count; plus QuotaChangeRequest {quotaId, proposedCount, status} |
| (changes for joint) | Schedule.kind (GROUP, JOINT); Post.jointScheduleId? (posts created only for a joint schedule); ScheduleSlot.contributingGroupId (which group must fill the slot) |
| MemberStats (view or table) | memberId, period, timesScheduled, timesNotScheduled, hours, perPost (JSON), lastDutyAt |
| AuditLog | id, groupId, actorId, action, entityType, entityId, before (JSON), after (JSON), createdAt |
| Notification | id, userId, type, payload, readAt |


## 6.1 Recurrence examples (RRULE)
| Routine wanted | RRULE stored |
|---|---|
| Every day | FREQ=DAILY |
| Monday and Tuesday | FREQ=WEEKLY;BYDAY=MO,TU |
| Every Monday only | FREQ=WEEKLY;BYDAY=MO |
| Every Tuesday of every 3rd week | FREQ=WEEKLY;INTERVAL=3;BYDAY=TU (with DTSTART) |
| Every 2 days | FREQ=DAILY;INTERVAL=2 |
| First Monday of each month | FREQ=MONTHLY;BYDAY=1MO |
| Last Friday of each month | FREQ=MONTHLY;BYDAY=-1FR |
| 1st and 15th of each month | FREQ=MONTHLY;BYMONTHDAY=1,15 |
| Weekdays only | FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR |


The mobile routine editor never shows RRULE text to users; it builds the rule from simple controls (frequency, interval, weekday chips, month options, start/end, exceptions).

# 7. Automatic Scheduling Engine (Fair Rotation)
## 7.1 Goals, in priority order
- Hard rules (never broken by auto-fill): member is an active group member; not Unavailable (approved sick/break/leave) during the slot; eligible for the post; not already on an overlapping slot; respects minimum rest hours and maximum shifts per day/week; locked assignments are kept.
- Post rotation: for each post, every eligible member serves there once before anyone serves there a second time. Each post keeps a rotation cycle; when all eligible members have served, a new cycle starts.
- Workload balance: prefer members with fewer duties (and hours) in the current week and month.
- Rest: prefer members whose last duty was longest ago; avoid giving the same person duty on consecutive days when others are available.
- Stability: when re-running auto-fill on an edited draft, change as few existing assignments as possible.
## 7.2 Algorithm (greedy with scoring)
autoFill(schedule, options):
  slots = empty, unlocked slots in schedule (filtered by options.posts/dates)
  sort slots by: date, start time, then "hardest first"
        (fewest eligible candidates first)
  for each slot:
    candidates = members passing ALL hard rules for this slot
    if candidates is empty:
       mark slot UNFILLED, record reason, continue
    for each candidate c compute score:
       rotationTier = 0 if c has NOT served this post in current cycle, else 1
       score = rotationTier * 1000
             + dutiesThisWeek(c) * 50
             + dutiesThisMonth(c) * 10
             + consecutiveDayPenalty(c) * 30
             - hoursSinceLastDuty(c) * 0.1
    choose candidate with the LOWEST score
    (ties broken by random seed stored on the schedule -> reproducible)
    assign; update in-memory counters (week, month, rotation, last duty)
    if every eligible member of the post has served in current cycle:
       start new cycle for that post
  return { assignments, unfilledSlots, warnings }

## 7.3 Rules for rotation counters
- Rotation counters are updated only when a schedule is SHARED (drafts use temporary in-memory counters).
- If a shared schedule is revised, counters are recalculated from all shared assignments for that post.
- New members join the current cycle as "not yet served", so they are picked soon.
- Removed members are dropped from the cycle; the cycle completes when all remaining eligible members have served.
- Manual assignments count toward rotation exactly like automatic ones.
## 7.4 Required engine tests
- Nobody repeats a post until all eligible members have served it (single post, 5 members, 10 days).
- Sick/break members are never auto-assigned during their approved period.
- No overlapping shifts; midnight-crossing shifts are handled correctly.
- Minimum rest hours and max shifts per day/week are respected.
- Locked slots are untouched on re-run.
- Not enough members: slots reported as UNFILLED with a reason, no crash.
- Same input + same seed gives the same output.
- Performance: 50 posts × 3 shifts × 7 days with 500 members completes in under 3 seconds.

# 8. Mobile Screens
| Area | Screens |
|---|---|
| Onboarding | Welcome; Phone number entry; OTP code; Profile setup; Contacts permission |
| Home (tabs) | Chats; My Duties; Groups; Settings |
| Chats | Chat list; Group chat; Direct chat; Chat info; Media viewer |
| Groups | Create group; Group info; Members list; Invite contacts; Invitations inbox (received); Join requests; Roles & permissions editor; Group settings (timezone, rest rules); Parent/child groups |
| Posts | Posts list (enabled/disabled filter); Create/Edit post; Shift editor; Routine editor with plain-language summary and next-dates preview; Restrictions |
| Scheduling (leaders) | Schedules list (drafts/shared/archived); New schedule (Daily/Weekly, start date); Schedule board (posts × shifts × days grid, color-coded slots); Member picker with availability states; Auto-fill options; Conflict & warnings panel; Not-scheduled panel; Revision history; Share confirmation |
| Requests (leaders) | Requests inbox (sick, break, swap); Request detail with approve/reject |
| Member | My Duties (today + upcoming, co-workers); My calendar; Group schedules viewer (by day/post/member); My Status (Normal/Sick/Break); Swap request; My stats |
| Joint scheduling | Joint scheduling card on group screen; Create joint schedule (shows code with Copy/Share); Join with code (enter code, preview, choose my group); Contribution plan (quota grid: posts × shifts × groups); Joint board (my group's slots editable, others read-only, group color badges); Ready / Finalize; Share to my group; Coordination chat |
| Profiles | Member profile with statistics (times scheduled / not scheduled, per post, hours, last duty) |
| Settings | Account; Notifications; Language; Privacy & blocked users; Delete account |


Schedule board design: rows = posts and their shifts, columns = days (weekly) or a single column (daily). Each slot shows member avatars. Colors: green = filled, grey = empty, orange = warning (over-assigned / rest rule), red = needs replacement / unfilled. Long-press to select, drag to swap. Undo/redo buttons in the top bar. On phones, the weekly view scrolls horizontally with a sticky post column; a day-by-day pager is offered as an alternative.

# 9. Non-Functional Requirements
| Area | Requirement |
|---|---|
| Security | HTTPS only; JWT access + rotating refresh tokens; tokens in Expo SecureStore; server-side permission checks on every endpoint; rate limiting on OTP and login; input validation with zod; hashed contact numbers. |
| Privacy | Contacts are never stored as plain numbers; users only discoverable by people with their number; account deletion; medical-note attachments visible only to request handlers. |
| Performance | App start under 3 s on mid-range Android; schedule board for 50 posts × 7 days loads under 2 s; chat message delivery under 1 s on good network. |
| Reliability | Messages queued and retried when offline; idempotent API for assignment edits; daily database backups. |
| Offline | Cached My Duties, shared schedules and recent chats are readable offline. |
| Scalability | Stateless API instances behind a load balancer; Socket.IO with Redis adapter; background jobs (notifications, reminders, status expiry) in BullMQ. |
| Audit | Every change to schedules, roles, membership and requests written to AuditLog and viewable by the Owner. |
| Localisation | All strings via i18next; dates/times in group timezone; English, then Kinyarwanda and French. |
| Accessibility | Minimum touch target 44 pt; dynamic font size support; color is never the only signal (icons + labels on slots). |


