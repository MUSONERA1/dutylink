import '../duties/routine.dart';

/// A person working on the same shift as me.
class CoWorker {
  const CoWorker({
    required this.userId,
    required this.name,
    this.rankTitle,
    this.groupName,
  });

  final String userId;
  final String name;
  final String? rankTitle;

  /// Their own group, which differs from mine in joint schedules.
  final String? groupName;

  factory CoWorker.fromJson(Map<String, dynamic> j) => CoWorker(
    userId: j['user_id'] as String,
    name: (j['name'] as String?) ?? '',
    rankTitle: j['rank_title'] as String?,
    groupName: j['group_name'] as String?,
  );
}

/// One of my duties in a shared schedule.
class MyDuty {
  const MyDuty({
    required this.assignmentId,
    required this.scheduleId,
    required this.groupId,
    required this.groupName,
    required this.dutyName,
    required this.dutyColor,
    required this.postName,
    required this.shiftName,
    required this.date,
    required this.startsAt,
    required this.endsAt,
    required this.startLocal,
    required this.endLocal,
    this.coWorkers = const [],
  });

  final String assignmentId;
  final String scheduleId;
  final String groupId;
  final String groupName;
  final String dutyName;
  final String dutyColor;
  final String postName;
  final String shiftName;

  /// The day in the group's time zone.
  final DateTime date;
  final DateTime startsAt;
  final DateTime endsAt;
  final String startLocal;
  final String endLocal;
  final List<CoWorker> coWorkers;

  factory MyDuty.fromJson(Map<String, dynamic> j) => MyDuty(
    assignmentId: j['assignment_id'] as String,
    scheduleId: j['schedule_id'] as String,
    groupId: j['group_id'] as String,
    groupName: j['group_name'] as String,
    dutyName: j['duty_name'] as String,
    dutyColor: (j['duty_color'] as String?) ?? '#1B3168',
    postName: j['post_name'] as String,
    shiftName: j['shift_name'] as String,
    date: parseDay(j['slot_date'] as String),
    startsAt: DateTime.parse(j['starts_at'] as String),
    endsAt: DateTime.parse(j['ends_at'] as String),
    startLocal: j['start_local'] as String,
    endLocal: j['end_local'] as String,
    coWorkers: ((j['co_workers'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(CoWorker.fromJson)
        .toList(),
  );
}

class ReminderSettings {
  const ReminderSettings({
    this.eveningEnabled = true,
    this.eveningHour = 20,
    this.hourBeforeEnabled = true,
  });

  final bool eveningEnabled;
  final int eveningHour;
  final bool hourBeforeEnabled;

  ReminderSettings copyWith({
    bool? eveningEnabled,
    int? eveningHour,
    bool? hourBeforeEnabled,
  }) => ReminderSettings(
    eveningEnabled: eveningEnabled ?? this.eveningEnabled,
    eveningHour: eveningHour ?? this.eveningHour,
    hourBeforeEnabled: hourBeforeEnabled ?? this.hourBeforeEnabled,
  );

  factory ReminderSettings.fromJson(Map<String, dynamic> j) => ReminderSettings(
    eveningEnabled: j['evening_enabled'] as bool,
    eveningHour: (j['evening_hour'] as num).toInt(),
    hourBeforeEnabled: j['hour_before_enabled'] as bool,
  );
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
    this.readAt,
  });

  final String id;
  final String type;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get unread => readAt == null;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id'] as String,
    type: j['type'] as String,
    payload: ((j['payload'] as Map?) ?? const {}).cast<String, dynamic>(),
    createdAt: DateTime.parse(j['created_at'] as String),
    readAt: j['read_at'] == null
        ? null
        : DateTime.parse(j['read_at'] as String),
  );
}

/// The checks shown before a schedule is shared.
class PreShareCheck {
  const PreShareCheck({
    required this.total,
    required this.filled,
    required this.unfilled,
    required this.needsReplacement,
    required this.withWarnings,
    required this.overAssigned,
  });

  final int total;
  final int filled;
  final int unfilled;
  final int needsReplacement;
  final int withWarnings;
  final int overAssigned;

  bool get hasWarnings =>
      unfilled > 0 ||
      needsReplacement > 0 ||
      withWarnings > 0 ||
      overAssigned > 0;

  factory PreShareCheck.fromJson(Map<String, dynamic> j) => PreShareCheck(
    total: (j['total'] as num).toInt(),
    filled: (j['filled'] as num).toInt(),
    unfilled: (j['unfilled'] as num).toInt(),
    needsReplacement: (j['needs_replacement'] as num).toInt(),
    withWarnings: (j['with_warnings'] as num).toInt(),
    overAssigned: (j['over_assigned'] as num).toInt(),
  );
}
