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
  });

  final String id;
  final String name;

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
    this.rankTitle,
    this.source,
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
  final String? rankTitle;
  final String? source;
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
    rankTitle: j['rank_title'] as String?,
    source: j['source'] as String?,
    warnings: ((j['warnings'] as List?) ?? const [])
        .cast<Map<String, dynamic>>(),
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

  bool get isDraft => status == 'DRAFT';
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
    lockedByName: j['locked_by_name'] as String?,
    lockedByMe: (j['locked_by_me'] as bool?) ?? false,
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
