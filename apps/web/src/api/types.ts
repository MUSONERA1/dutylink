/** The shapes returned by the database functions (the same ones the phone app uses). */

export interface GroupSummary {
  id: string;
  name: string;
  description: string | null;
  timezone: string;
  is_admin: boolean;
  member_count: number;
  community_id: string | null;
  community_name: string | null;
}

export interface GroupMember {
  user_id: string;
  display_name: string;
  rank_title: string | null;
  role_name: string | null;
  qualification_tags: string[];
  is_admin: boolean;
}

export interface CommunitySummary {
  id: string;
  name: string;
  description: string | null;
  is_admin: boolean;
  group_count?: number;
}

export interface GroupCoverage {
  id: string;
  name: string;
  admin_name: string;
  members: number;
  required: number;
  filled: number;
  open_places: number;
  away: number;
  needs_replacement: number;
  schedules_today: number;
}

/** The community at a glance for its admin: today's coverage, open places, who is away. */
export interface CommunityOverview {
  groups: GroupCoverage[];
  totals: {
    groups: number;
    members: number;
    required: number;
    filled: number;
    open_places: number;
    away: number;
    needs_replacement: number;
  };
}

export interface Shift {
  id: string;
  name: string;
  start_time: string;
  end_time: string;
  crosses_midnight: boolean;
  manpower: number;
}

export interface Post {
  id: string;
  name: string;
  location: string | null;
  enabled: boolean;
  rrule: string;
  shifts: Shift[];
}

export interface Duty {
  id: string;
  name: string;
  color: string;
  enabled: boolean;
  posts: Post[];
}

export interface ScheduleSummary {
  id: string;
  name: string;
  status: 'DRAFT' | 'SHARED' | 'ARCHIVED';
  period_type: 'DAILY' | 'WEEKLY' | 'TWO_WEEKS' | 'MONTHLY';
  start_date: string;
  end_date: string;
  duty_names: string[];
  slot_count: number;
  filled_count: number;
  kind: 'GROUP' | 'JOINT';
  locked_by_name: string | null;
}

export interface Slot {
  id: string;
  duty_name: string;
  duty_color: string;
  post_name: string;
  shift_name: string;
  date: string;
  unit: number;
  start_local: string;
  end_local: string;
  starts_at: string;
  locked: boolean;
  needs_replacement: boolean;
  user_id: string | null;
  user_name: string | null;
  rank_title: string | null;
  source: 'MANUAL' | 'AUTO' | 'SWAP' | null;
  member_group_id: string | null;
  member_group_name: string | null;
  changed_rev: number;
  warnings: Array<{ code: string }>;
}

export interface Board {
  id: string;
  group_id: string;
  name: string;
  kind: 'GROUP' | 'JOINT';
  status: 'DRAFT' | 'SHARED' | 'ARCHIVED';
  start_date: string;
  end_date: string;
  published_revision: number;
  locked_by_name: string | null;
  locked_by_me: boolean;
  slots: Slot[];
  joint: { stage: string; my_groups: Array<{ id: string; name: string }> } | null;
}

export type CandidateState =
  | 'AVAILABLE'
  | 'ASSIGNED_HERE'
  | 'ASSIGNED_ELSEWHERE'
  | 'UNAVAILABLE'
  | 'NOT_ELIGIBLE'
  | 'REST_VIOLATION'
  | 'MAX_SHIFTS'
  | 'HAS_TASK';

export interface Candidate {
  user_id: string;
  display_name: string;
  rank_title: string | null;
  state: CandidateState;
  problems: Array<Record<string, unknown>>;
  duties_in_schedule: number;
}

export interface UnscheduledMember {
  user_id: string;
  display_name: string;
  availability: 'AVAILABLE' | 'SICK' | 'BREAK' | 'LEAVE';
}

export type Op =
  | { op: 'assign'; slot: string; user: string; source?: string }
  | { op: 'remove'; slot: string }
  | { op: 'swap'; a: string; b: string }
  | { op: 'lock'; slot: string }
  | { op: 'unlock'; slot: string }
  | { op: 'set'; slot: string; user: string | null; locked: boolean; source?: string };

export interface ApplyResult {
  applied: boolean;
  changed?: number;
  problems: Array<{ slot: string; user: string; problems: Array<Record<string, unknown>> }>;
  inverse: Op[];
}

export interface AutoFillResult {
  filled: number;
  kept: number;
  considered: number;
  unfilled: Array<{ slot: string; reason: string }>;
  inverse: Op[];
}

export interface TaskRow {
  id: string;
  title: string;
  timing: 'ONCE' | 'ROUTINE';
  assign_mode: 'FIXED' | 'ROTATE' | 'POST_SHIFT';
  priority: 'NORMAL' | 'HIGH';
  active: boolean;
  done_count: number | null;
  pending_count: number | null;
  overdue_count: number | null;
}

export interface MemberStatsRow {
  user_id: string;
  display_name: string;
  rank_title: string | null;
  times_scheduled: number;
  hours: string | number;
  days_not_scheduled: number;
  tasks_done: number;
  tasks_overdue: number;
  last_duty_at: string | null;
}

export interface MyDuty {
  assignment_id: string;
  group_name: string;
  post_name: string;
  shift_name: string;
  slot_date: string;
  start_local: string;
  end_local: string;
}
