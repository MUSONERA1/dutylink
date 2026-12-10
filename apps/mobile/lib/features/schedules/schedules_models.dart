/// One row of the schedules list.
class ScheduleSummary {
  const ScheduleSummary({
    required this.id,
    required this.name,
    required this.status,
    required this.periodType,
    required this.startDate,
    required this.endDate,
    required this.dutyNames,
    required this.slotCount,
    required this.filledCount,
    this.lockedByName,
    this.kind = 'GROUP',
    this.jointStage,
    this.hostGroupName,
    this.iAmHost = true,
    this.myGroupShared = false,
  });

  final String id;
  final String name;

  /// GROUP, or JOINT when shared with other groups of the community by a code.
  final String kind;
  final String? jointStage;
  final String? hostGroupName;
  final bool iAmHost;
  final bool myGroupShared;

  bool get isJoint => kind == 'JOINT';

  /// DRAFT, SHARED or ARCHIVED.
  final String status;
  final String periodType;
  final DateTime startDate;
  final DateTime endDate;
  final List<String> dutyNames;
  final int slotCount;
  final int filledCount;
  final String? lockedByName;

  bool get isDraft => status == 'DRAFT';

  factory ScheduleSummary.fromJson(Map<String, dynamic> j) => ScheduleSummary(
    id: j['id'] as String,
    name: j['name'] as String,
    status: j['status'] as String,
    periodType: j['period_type'] as String,
    startDate: DateTime.parse(j['start_date'] as String),
    endDate: DateTime.parse(j['end_date'] as String),
    dutyNames: ((j['duty_names'] as List?) ?? const []).cast<String>(),
    slotCount: (j['slot_count'] as num).toInt(),
    filledCount: (j['filled_count'] as num).toInt(),
    lockedByName: j['locked_by_name'] as String?,
    kind: (j['kind'] as String?) ?? 'GROUP',
    jointStage: j['joint_stage'] as String?,
    hostGroupName: j['host_group_name'] as String?,
    iAmHost: (j['i_am_host'] as bool?) ?? true,
    myGroupShared: (j['my_group_shared'] as bool?) ?? false,
  );
}

/// One required person on one post, shift and day.
class BoardSlot {
  const BoardSlot({
    required this.id,
    required this.dutyName,
    required this.dutyColor,
    required this.postName,
    required this.shiftName,
    required this.date,
    required this.unit,
    required this.startsAt,
    required this.endsAt,
    this.startLocal = '',
    this.endLocal = '',
    required this.locked,
    required this.needsReplacement,
    this.userId,
    this.userName,
    this.userPhoto,
    this.rankTitle,
    this.source,
    this.memberGroupId,
    this.memberGroupName,
    this.changedRev = 0,
    this.warnings = const [],
  });

  final String id;
  final String dutyName;
  final String dutyColor;
  final String postName;
  final String shiftName;
  final DateTime date;
  final int unit;
  final DateTime startsAt;
  final DateTime endsAt;

  /// "HH:MM" in the group's time zone.
  final String startLocal;
  final String endLocal;
  final bool locked;
  final bool needsReplacement;
  final String? userId;
  final String? userName;

  /// The person's picture (storage path).
  final String? userPhoto;
  final String? rankTitle;
  final String? source;

  /// The group the person comes from (differs from the host in joint schedules).
  final String? memberGroupId;
  final String? memberGroupName;

  /// The revision of the shared schedule that last changed this slot (0 = never).
  final int changedRev;
  final List<Map<String, dynamic>> warnings;

  bool get filled => userId != null;
  bool get isAuto => source == 'AUTO';
  bool get hasWarning => filled && warnings.isNotEmpty;

  /// Slots with the same duty, post and shift form one row of the board.
  String get rowKey => '$dutyName|$postName|$shiftName';

  /// Minutes from midnight (UTC) of the slot's date to its start; orders shifts within a post.
  int get startOrder => startsAt
      .difference(DateTime.utc(date.year, date.month, date.day))
      .inMinutes;

  factory BoardSlot.fromJson(Map<String, dynamic> j) => BoardSlot(
    id: j['id'] as String,
    dutyName: j['duty_name'] as String,
    dutyColor: (j['duty_color'] as String?) ?? '#1B3168',
    postName: j['post_name'] as String,
    shiftName: j['shift_name'] as String,
    date: DateTime.parse(j['date'] as String),
    unit: (j['unit'] as num).toInt(),
    startsAt: DateTime.parse(j['starts_at'] as String),
    endsAt: DateTime.parse(j['ends_at'] as String),
    startLocal: (j['start_local'] as String?) ?? '',
    endLocal: (j['end_local'] as String?) ?? '',
    locked: j['locked'] as bool,
    needsReplacement: j['needs_replacement'] as bool,
    userId: j['user_id'] as String?,
    userName: j['user_name'] as String?,
    userPhoto: j['user_photo'] as String?,
    rankTitle: j['rank_title'] as String?,
    source: j['source'] as String?,
    memberGroupId: j['member_group_id'] as String?,
    memberGroupName: j['member_group_name'] as String?,
    changedRev: (j['changed_rev'] as num?)?.toInt() ?? 0,
    warnings: ((j['warnings'] as List?) ?? const [])
        .cast<Map<String, dynamic>>(),
  );
}

/// A group taking part in a joint schedule.
class JointParticipant {
  const JointParticipant({
    required this.groupId,
    required this.name,
    required this.status,
    required this.ready,
    required this.isHost,
    required this.shared,
    required this.filled,
  });

  final String groupId;
  final String name;

  /// JOINED, or PENDING while the host has not accepted the group.
  final String status;
  final bool ready;
  final bool isHost;
  final bool shared;
  final int filled;

  factory JointParticipant.fromJson(Map<String, dynamic> j) => JointParticipant(
    groupId: j['group_id'] as String,
    name: j['name'] as String,
    status: j['status'] as String,
    ready: j['ready'] as bool,
    isHost: j['is_host'] as bool,
    shared: j['shared'] as bool,
    filled: (j['filled'] as num).toInt(),
  );
}

class MyGroup {
  const MyGroup(this.id, this.name);

  final String id;
  final String name;
}

/// What is special about a schedule shared with other groups by a code.
class JointInfo {
  const JointInfo({
    required this.stage,
    required this.hostGroupId,
    required this.hostGroupName,
    this.code,
    this.codeExpiresAt,
    this.requireApproval = false,
    this.myGroups = const [],
    this.participants = const [],
  });

  /// COLLECTING (groups fill slots) or FINALIZED (host closed it, groups share it).
  final String stage;
  final String hostGroupId;
  final String hostGroupName;

  /// Only the host's schedulers see the code.
  final String? code;
  final DateTime? codeExpiresAt;
  final bool requireApproval;

  /// My groups that take part and where I may schedule.
  final List<MyGroup> myGroups;
  final List<JointParticipant> participants;

  bool get collecting => stage == 'COLLECTING';

  factory JointInfo.fromJson(Map<String, dynamic> j) => JointInfo(
    stage: j['stage'] as String,
    hostGroupId: j['host_group_id'] as String,
    hostGroupName: j['host_group_name'] as String,
    code: j['code'] as String?,
    codeExpiresAt: j['code_expires_at'] == null
        ? null
        : DateTime.parse(j['code_expires_at'] as String),
    requireApproval: (j['require_approval'] as bool?) ?? false,
    myGroups: ((j['my_groups'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((g) => MyGroup(g['id'] as String, g['name'] as String))
        .toList(),
    participants: ((j['participants'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(JointParticipant.fromJson)
        .toList(),
  );
}

/// The preview of a code before joining.
class JointPreview {
  const JointPreview({
    required this.scheduleId,
    required this.name,
    required this.hostGroup,
    required this.startDate,
    required this.endDate,
    required this.duties,
    required this.posts,
    required this.groups,
    required this.slotCount,
    required this.alreadyJoined,
    required this.requireApproval,
  });

  final String scheduleId;
  final String name;
  final String hostGroup;
  final DateTime startDate;
  final DateTime endDate;
  final List<String> duties;
  final List<String> posts;
  final List<String> groups;
  final int slotCount;
  final bool alreadyJoined;
  final bool requireApproval;

  factory JointPreview.fromJson(Map<String, dynamic> j) => JointPreview(
    scheduleId: j['schedule_id'] as String,
    name: j['name'] as String,
    hostGroup: j['host_group'] as String,
    startDate: DateTime.parse(j['start_date'] as String),
    endDate: DateTime.parse(j['end_date'] as String),
    duties: (j['duties'] as List).cast<String>(),
    posts: (j['posts'] as List).cast<String>(),
    groups: (j['groups'] as List).cast<String>(),
    slotCount: (j['slot_count'] as num).toInt(),
    alreadyJoined: j['already_joined'] as bool,
    requireApproval: j['require_approval'] as bool,
  );
}

class ScheduleBoard {
  const ScheduleBoard({
    required this.id,
    required this.groupId,
    required this.name,
    required this.status,
    required this.periodType,
    required this.startDate,
    required this.endDate,
    required this.revision,
    required this.timezone,
    required this.slots,
    this.lockedByName,
    this.lockedByMe = false,
    this.kind = 'GROUP',
    this.joint,
    this.publishedRevision = 0,
  });

  final String id;
  final String groupId;
  final String name;
  final String status;
  final String periodType;
  final DateTime startDate;
  final DateTime endDate;
  final int revision;
  final String timezone;
  final List<BoardSlot> slots;
  final String? lockedByName;
  final bool lockedByMe;
  final String kind;
  final JointInfo? joint;

  /// 1 when first shared; every later edit adds one.
  final int publishedRevision;

  /// The same schedule with only some of its slots (one duty at a time).
  ScheduleBoard withSlots(List<BoardSlot> only) => ScheduleBoard(
    id: id,
    groupId: groupId,
    name: name,
    status: status,
    periodType: periodType,
    startDate: startDate,
    endDate: endDate,
    revision: revision,
    timezone: timezone,
    slots: only,
    lockedByName: lockedByName,
    lockedByMe: lockedByMe,
    kind: kind,
    joint: joint,
    publishedRevision: publishedRevision,
  );

  /// One line per duty of the schedule, in the order they appear: its name, colour, first
  /// and last day and how many places are filled.
  List<DutyPart> get duties {
    final byName = <String, List<BoardSlot>>{};
    for (final s in slots) {
      byName.putIfAbsent(s.dutyName, () => []).add(s);
    }
    return [
      for (final e in byName.entries)
        DutyPart(
          name: e.key,
          color: e.value.first.dutyColor,
          first: e.value
              .map((s) => s.date)
              .reduce((a, b) => a.isBefore(b) ? a : b),
          last: e.value
              .map((s) => s.date)
              .reduce((a, b) => a.isAfter(b) ? a : b),
          filled: e.value.where((s) => s.filled).length,
          total: e.value.length,
          slots: e.value,
        ),
    ];
  }

  bool get isDraft => status == 'DRAFT';
  bool get isJoint => kind == 'JOINT';
  bool get isShared => status == 'SHARED';
  int get filled => slots.where((s) => s.filled).length;

  /// Edited by somebody else right now.
  bool get lockedByOther => lockedByName != null && !lockedByMe;

  factory ScheduleBoard.fromJson(Map<String, dynamic> j) => ScheduleBoard(
    id: j['id'] as String,
    groupId: j['group_id'] as String,
    name: j['name'] as String,
    status: j['status'] as String,
    periodType: j['period_type'] as String,
    startDate: DateTime.parse(j['start_date'] as String),
    endDate: DateTime.parse(j['end_date'] as String),
    revision: (j['revision'] as num).toInt(),
    timezone: (j['timezone'] as String?) ?? 'UTC',
    kind: (j['kind'] as String?) ?? 'GROUP',
    publishedRevision: (j['published_revision'] as num?)?.toInt() ?? 0,
    lockedByName: j['locked_by_name'] as String?,
    lockedByMe: (j['locked_by_me'] as bool?) ?? false,
    joint: j['joint'] == null
        ? null
        : JointInfo.fromJson(j['joint'] as Map<String, dynamic>),
    slots: ((j['slots'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(BoardSlot.fromJson)
        .toList(),
  );
}

/// How a member stands for a slot (the picker groups people by this).
enum CandidateState {
  available,
  assignedHere,
  assignedElsewhere,
  unavailable,
  notEligible,
  restViolation,
  maxShifts;

  static CandidateState parse(String s) => switch (s) {
    'AVAILABLE' => available,
    'ASSIGNED_HERE' => assignedHere,
    'ASSIGNED_ELSEWHERE' => assignedElsewhere,
    'UNAVAILABLE' => unavailable,
    'NOT_ELIGIBLE' => notEligible,
    'REST_VIOLATION' => restViolation,
    _ => maxShifts,
  };

  /// Anything but available needs a reason to override.
  bool get needsReason => this != available && this != assignedHere;
}

class Candidate {
  const Candidate({
    required this.userId,
    required this.displayName,
    this.rankTitle,
    this.tags = const [],
    required this.state,
    this.problems = const [],
    this.dutiesInSchedule = 0,
  });

  final String userId;
  final String displayName;
  final String? rankTitle;
  final List<String> tags;
  final CandidateState state;
  final List<Map<String, dynamic>> problems;
  final int dutiesInSchedule;

  factory Candidate.fromJson(Map<String, dynamic> j) => Candidate(
    userId: j['user_id'] as String,
    displayName: j['display_name'] as String,
    rankTitle: j['rank_title'] as String?,
    tags: ((j['qualification_tags'] as List?) ?? const []).cast<String>(),
    state: CandidateState.parse(j['state'] as String),
    problems: ((j['problems'] as List?) ?? const [])
        .cast<Map<String, dynamic>>(),
    dutiesInSchedule: (j['duties_in_schedule'] as num?)?.toInt() ?? 0,
  );
}

/// What the server answered to a batch of edits.
class ApplyResult {
  const ApplyResult({
    required this.applied,
    this.problems = const [],
    this.inverse = const [],
  });

  /// False when the batch was not applied because it needs a reason (see [problems]).
  final bool applied;
  final List<Map<String, dynamic>> problems;

  /// The batch that undoes this one.
  final List<Map<String, dynamic>> inverse;

  factory ApplyResult.fromJson(Map<String, dynamic> j) => ApplyResult(
    applied: j['applied'] as bool,
    problems: ((j['problems'] as List?) ?? const [])
        .cast<Map<String, dynamic>>(),
    inverse: ((j['inverse'] as List?) ?? const []).cast<Map<String, dynamic>>(),
  );
}

/// One slot the auto-fill could not fill, and why.
class UnfilledSlot {
  const UnfilledSlot({required this.slotId, required this.reason});

  final String slotId;

  /// NO_ELIGIBLE_MEMBERS, ALL_UNAVAILABLE, ALL_BUSY or LIMITS_REACHED.
  final String reason;
}

/// What the automatic fair-rotation fill did.
class AutoFillResult {
  const AutoFillResult({
    required this.filled,
    required this.kept,
    required this.considered,
    this.unfilled = const [],
    this.inverse = const [],
  });

  final int filled;

  /// Manual and locked assignments left as they were.
  final int kept;

  /// How many slots it tried to fill.
  final int considered;
  final List<UnfilledSlot> unfilled;

  /// The batch that undoes the whole auto-fill in one step.
  final List<Map<String, dynamic>> inverse;

  factory AutoFillResult.fromJson(Map<String, dynamic> j) => AutoFillResult(
    filled: (j['filled'] as num).toInt(),
    kept: (j['kept'] as num).toInt(),
    considered: (j['considered'] as num).toInt(),
    unfilled: ((j['unfilled'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (u) => UnfilledSlot(
            slotId: u['slot'] as String,
            reason: u['reason'] as String,
          ),
        )
        .toList(),
    inverse: ((j['inverse'] as List?) ?? const []).cast<Map<String, dynamic>>(),
  );
}

/// The answer to entering a code: NOT_FOUND, JOINED, PENDING (waiting for the host) or ALREADY.
class JoinResult {
  const JoinResult(this.status, this.scheduleId);

  final String status;
  final String? scheduleId;
}

/// A duty inside one schedule (see [ScheduleBoard.duties]).
class DutyPart {
  const DutyPart({
    required this.name,
    required this.color,
    required this.first,
    required this.last,
    required this.filled,
    required this.total,
    required this.slots,
  });

  final String name;
  final String color;
  final DateTime first;
  final DateTime last;
  final int filled;
  final int total;
  final List<BoardSlot> slots;
}
