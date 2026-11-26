import 'routine.dart';

/// Who may be put on a post. Empty restriction = everyone in the group.
class PostRestriction {
  const PostRestriction({this.memberIds = const [], this.tags = const []});

  final List<String> memberIds;
  final List<String> tags;

  bool get isEveryone => memberIds.isEmpty && tags.isEmpty;

  factory PostRestriction.fromJson(Map<String, dynamic>? json) =>
      PostRestriction(
        memberIds: ((json?['memberIds'] as List?) ?? const []).cast<String>(),
        tags: ((json?['tags'] as List?) ?? const []).cast<String>(),
      );

  Map<String, Object> toJson() => {'memberIds': memberIds, 'tags': tags};
}

class ShiftView {
  const ShiftView({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.crossesMidnight,
    required this.manpower,
    this.rruleOverride,
  });

  final String id;
  final String name;

  /// "HH:MM" in the group's time zone.
  final String startTime;
  final String endTime;
  final bool crossesMidnight;
  final int manpower;
  final String? rruleOverride;

  factory ShiftView.fromJson(Map<String, dynamic> j) => ShiftView(
    id: j['id'] as String,
    name: j['name'] as String,
    startTime: j['start_time'] as String,
    endTime: j['end_time'] as String,
    crossesMidnight: j['crosses_midnight'] as bool,
    manpower: (j['manpower'] as num).toInt(),
    rruleOverride: j['rrule_override'] as String?,
  );
}

class PostView {
  const PostView({
    required this.id,
    required this.name,
    this.description,
    this.location,
    required this.enabled,
    required this.rrule,
    this.startsOn,
    this.endsOn,
    this.exDates = const [],
    this.restriction = const PostRestriction(),
    this.shifts = const [],
  });

  final String id;
  final String name;
  final String? description;
  final String? location;
  final bool enabled;
  final String rrule;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final List<DateTime> exDates;
  final PostRestriction restriction;
  final List<ShiftView> shifts;

  int get totalManpower => shifts.fold(0, (a, s) => a + s.manpower);

  factory PostView.fromJson(Map<String, dynamic> j) => PostView(
    id: j['id'] as String,
    name: j['name'] as String,
    description: j['description'] as String?,
    location: j['location'] as String?,
    enabled: j['enabled'] as bool,
    rrule: j['rrule'] as String,
    startsOn: j['starts_on'] == null
        ? null
        : parseDay(j['starts_on'] as String),
    endsOn: j['ends_on'] == null ? null : parseDay(j['ends_on'] as String),
    exDates: ((j['ex_dates'] as List?) ?? const [])
        .map((e) => parseDay(e as String))
        .toList(),
    restriction: PostRestriction.fromJson(
      j['restriction'] as Map<String, dynamic>?,
    ),
    shifts: ((j['shifts'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(ShiftView.fromJson)
        .toList(),
  );
}

class DutyView {
  const DutyView({
    required this.id,
    required this.name,
    this.description,
    required this.color,
    this.startDate,
    this.endDate,
    required this.enabled,
    required this.isJoint,
    this.fromCommunity = false,
    this.posts = const [],
  });

  final String id;
  final String name;
  final String? description;

  /// "#RRGGBB".
  final String color;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool enabled;
  final bool isJoint;

  /// Given by the community: the group admin can switch posts on or off and change the number
  /// of people, but cannot add, remove or rename posts and shifts.
  final bool fromCommunity;
  final List<PostView> posts;

  factory DutyView.fromJson(Map<String, dynamic> j) => DutyView(
    id: j['id'] as String,
    name: j['name'] as String,
    description: j['description'] as String?,
    color: (j['color'] as String?) ?? '#1B3168',
    startDate: j['start_date'] == null
        ? null
        : parseDay(j['start_date'] as String),
    endDate: j['end_date'] == null ? null : parseDay(j['end_date'] as String),
    enabled: j['enabled'] as bool,
    isJoint: (j['is_joint'] as bool?) ?? false,
    fromCommunity: (j['from_community'] as bool?) ?? false,
    posts: ((j['posts'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(PostView.fromJson)
        .toList(),
  );
}
