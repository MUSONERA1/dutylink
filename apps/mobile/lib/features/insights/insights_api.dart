import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import '../duties/routine.dart';

/// A member with no duty in a schedule, and whether they could take one.
class UnscheduledMember {
  const UnscheduledMember({
    required this.userId,
    required this.displayName,
    required this.availability,
    this.rankTitle,
    this.groupName,
    this.offUntil,
  });

  final String userId;
  final String displayName;
  final String? rankTitle;
  final String? groupName;

  /// AVAILABLE, SICK, BREAK or LEAVE.
  final String availability;
  final DateTime? offUntil;

  bool get available => availability == 'AVAILABLE';

  factory UnscheduledMember.fromJson(Map<String, dynamic> j) =>
      UnscheduledMember(
        userId: j['user_id'] as String,
        displayName: j['display_name'] as String,
        rankTitle: j['rank_title'] as String?,
        groupName: j['group_name'] as String?,
        availability: j['availability'] as String,
        offUntil: j['off_until'] == null
            ? null
            : parseDay(j['off_until'] as String),
      );
}

class MemberStats {
  const MemberStats({
    required this.userId,
    required this.name,
    required this.from,
    required this.to,
    required this.timesScheduled,
    required this.daysNotScheduled,
    required this.hours,
    required this.perPost,
    required this.tasksDone,
    required this.tasksOverdue,
    required this.currentStatus,
    this.lastDutyAt,
  });

  final String userId;
  final String name;
  final DateTime from;
  final DateTime to;
  final int timesScheduled;
  final int daysNotScheduled;
  final double hours;
  final List<({String post, int count})> perPost;
  final int tasksDone;
  final int tasksOverdue;
  final DateTime? lastDutyAt;

  /// NORMAL, SICK or BREAK.
  final String currentStatus;

  factory MemberStats.fromJson(Map<String, dynamic> j) => MemberStats(
    userId: j['user_id'] as String,
    name: (j['name'] as String?) ?? '',
    from: parseDay(j['from'] as String),
    to: parseDay(j['to'] as String),
    timesScheduled: (j['times_scheduled'] as num).toInt(),
    daysNotScheduled: (j['days_not_scheduled'] as num).toInt(),
    hours: (j['hours'] as num).toDouble(),
    perPost: [
      for (final p
          in ((j['per_post'] as List?) ?? const [])
              .cast<Map<String, dynamic>>())
        (post: p['post'] as String, count: (p['count'] as num).toInt()),
    ],
    tasksDone: (j['tasks_done'] as num).toInt(),
    tasksOverdue: (j['tasks_overdue'] as num).toInt(),
    lastDutyAt: j['last_duty_at'] == null
        ? null
        : DateTime.parse(j['last_duty_at'] as String),
    currentStatus: (j['current_status'] as String?) ?? 'NORMAL',
  );
}

class MemberStatsRow {
  const MemberStatsRow({
    required this.userId,
    required this.displayName,
    required this.timesScheduled,
    required this.hours,
    required this.daysNotScheduled,
    required this.tasksDone,
    required this.tasksOverdue,
    this.rankTitle,
    this.lastDutyAt,
  });

  final String userId;
  final String displayName;
  final String? rankTitle;
  final int timesScheduled;
  final double hours;
  final int daysNotScheduled;
  final int tasksDone;
  final int tasksOverdue;
  final DateTime? lastDutyAt;

  factory MemberStatsRow.fromJson(Map<String, dynamic> j) => MemberStatsRow(
    userId: j['user_id'] as String,
    displayName: j['display_name'] as String,
    rankTitle: j['rank_title'] as String?,
    timesScheduled: (j['times_scheduled'] as num).toInt(),
    hours: double.parse('${j['hours']}'),
    daysNotScheduled: (j['days_not_scheduled'] as num).toInt(),
    tasksDone: (j['tasks_done'] as num).toInt(),
    tasksOverdue: (j['tasks_overdue'] as num).toInt(),
    lastDutyAt: j['last_duty_at'] == null
        ? null
        : DateTime.parse(j['last_duty_at'] as String),
  );
}

/// A colleague I could hand a duty to, with the duties we could exchange.
class SwapCandidate {
  const SwapCandidate({
    required this.userId,
    required this.displayName,
    this.rankTitle,
    this.duties = const [],
  });

  final String userId;
  final String displayName;
  final String? rankTitle;
  final List<SwapDuty> duties;
}

class SwapDuty {
  const SwapDuty({
    required this.assignmentId,
    required this.post,
    required this.shift,
    required this.date,
    required this.start,
    required this.end,
  });

  final String assignmentId;
  final String post;
  final String shift;
  final DateTime date;
  final String start;
  final String end;
}

class SwapRequestView {
  const SwapRequestView({
    required this.id,
    required this.status,
    required this.requesterId,
    required this.requesterName,
    required this.targetId,
    required this.targetName,
    required this.givePost,
    required this.giveShift,
    required this.giveDate,
    required this.giveStart,
    required this.giveEnd,
    this.note,
    this.takePost,
    this.takeShift,
    this.takeDate,
    this.takeStart,
    this.takeEnd,
    this.decisionComment,
  });

  final String id;

  /// PENDING_TARGET, PENDING_SCHEDULER, APPROVED, REJECTED or CANCELLED.
  final String status;
  final String requesterId;
  final String requesterName;
  final String targetId;
  final String targetName;
  final String? note;
  final String givePost;
  final String giveShift;
  final DateTime giveDate;
  final String giveStart;
  final String giveEnd;
  final String? takePost;
  final String? takeShift;
  final DateTime? takeDate;
  final String? takeStart;
  final String? takeEnd;
  final String? decisionComment;

  bool get exchange => takePost != null;
  bool get open => status == 'PENDING_TARGET' || status == 'PENDING_SCHEDULER';

  factory SwapRequestView.fromJson(Map<String, dynamic> j) => SwapRequestView(
    id: j['id'] as String,
    status: j['status'] as String,
    requesterId: j['requester_id'] as String,
    requesterName: j['requester_name'] as String,
    targetId: j['target_id'] as String,
    targetName: j['target_name'] as String,
    note: j['note'] as String?,
    givePost: j['give_post'] as String,
    giveShift: j['give_shift'] as String,
    giveDate: parseDay(j['give_date'] as String),
    giveStart: j['give_start'] as String,
    giveEnd: j['give_end'] as String,
    takePost: j['take_post'] as String?,
    takeShift: j['take_shift'] as String?,
    takeDate: j['take_date'] == null
        ? null
        : parseDay(j['take_date'] as String),
    takeStart: j['take_start'] as String?,
    takeEnd: j['take_end'] as String?,
    decisionComment: j['decision_comment'] as String?,
  );
}

class ScheduleRevision {
  const ScheduleRevision({
    required this.number,
    required this.createdAt,
    required this.added,
    required this.removed,
    required this.changes,
    this.byName,
  });

  final int number;
  final DateTime createdAt;
  final String? byName;
  final int added;
  final int removed;
  final List<RevisionChange> changes;

  factory ScheduleRevision.fromJson(Map<String, dynamic> j) => ScheduleRevision(
    number: (j['number'] as num).toInt(),
    createdAt: DateTime.parse(j['created_at'] as String),
    byName: j['by_name'] as String?,
    added: (j['added'] as num).toInt(),
    removed: (j['removed'] as num).toInt(),
    changes: ((j['changes'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(RevisionChange.fromJson)
        .toList(),
  );
}

class RevisionChange {
  const RevisionChange({
    required this.post,
    required this.shift,
    required this.date,
    this.from,
    this.to,
  });

  final String post;
  final String shift;
  final DateTime date;
  final String? from;
  final String? to;

  factory RevisionChange.fromJson(Map<String, dynamic> j) => RevisionChange(
    post: j['post'] as String,
    shift: j['shift'] as String,
    date: parseDay(j['date'] as String),
    from: j['from'] as String?,
    to: j['to'] as String?,
  );
}

abstract class InsightsApi {
  Future<List<UnscheduledMember>> unscheduled(String scheduleId);
  Future<MemberStats> memberStats(
    String groupId,
    String userId,
    DateTime from,
    DateTime to,
  );
  Future<List<MemberStatsRow>> groupStats(
    String groupId,
    DateTime from,
    DateTime to,
  );
  Future<List<SwapCandidate>> swapCandidates(String assignmentId);
  Future<void> requestSwap(
    String assignmentId,
    String targetUser, {
    String? targetAssignment,
    String? note,
  });
  Future<void> respondSwap(String swapId, bool accept);
  Future<void> cancelSwap(String swapId);
  Future<void> decideSwap(String swapId, bool approve, {String? comment});
  Future<List<SwapRequestView>> swaps(String groupId, {required bool inbox});
  Future<List<ScheduleRevision>> revisions(String scheduleId);
}

class SupabaseInsightsApi implements InsightsApi {
  SupabaseInsightsApi(this._client);

  final SupabaseClient _client;

  List<Map<String, dynamic>> _rows(dynamic d) =>
      (d as List).cast<Map<String, dynamic>>();

  @override
  Future<List<UnscheduledMember>> unscheduled(String scheduleId) async => _rows(
    await _client.rpc(
      'unscheduled_members',
      params: {'p_schedule': scheduleId},
    ),
  ).map(UnscheduledMember.fromJson).toList();

  @override
  Future<MemberStats> memberStats(
    String groupId,
    String userId,
    DateTime from,
    DateTime to,
  ) async => MemberStats.fromJson(
    await _client.rpc(
          'member_stats',
          params: {
            'p_group': groupId,
            'p_user': userId,
            'p_from': isoDay(from),
            'p_to': isoDay(to),
          },
        )
        as Map<String, dynamic>,
  );

  @override
  Future<List<MemberStatsRow>> groupStats(
    String groupId,
    DateTime from,
    DateTime to,
  ) async => _rows(
    await _client.rpc(
      'list_member_stats',
      params: {'p_group': groupId, 'p_from': isoDay(from), 'p_to': isoDay(to)},
    ),
  ).map(MemberStatsRow.fromJson).toList();

  @override
  Future<List<SwapCandidate>> swapCandidates(String assignmentId) async {
    final rows = _rows(
      await _client.rpc(
        'swap_candidates',
        params: {'p_assignment': assignmentId},
      ),
    );
    final byUser = <String, SwapCandidate>{};
    for (final r in rows) {
      final id = r['user_id'] as String;
      final duty = r['assignment_id'] == null
          ? null
          : SwapDuty(
              assignmentId: r['assignment_id'] as String,
              post: r['post_name'] as String,
              shift: r['shift_name'] as String,
              date: parseDay(r['slot_date'] as String),
              start: r['start_local'] as String,
              end: r['end_local'] as String,
            );
      final cur = byUser[id];
      byUser[id] = SwapCandidate(
        userId: id,
        displayName: r['display_name'] as String,
        rankTitle: r['rank_title'] as String?,
        duties: [...?cur?.duties, ?duty],
      );
    }
    return byUser.values.toList();
  }

  @override
  Future<void> requestSwap(
    String assignmentId,
    String targetUser, {
    String? targetAssignment,
    String? note,
  }) async {
    await _client.rpc(
      'request_swap',
      params: {
        'p_assignment': assignmentId,
        'p_target': targetUser,
        'p_target_assignment': targetAssignment,
        'p_note': note,
      },
    );
  }

  @override
  Future<void> respondSwap(String swapId, bool accept) async {
    await _client.rpc(
      'respond_swap',
      params: {'p_swap': swapId, 'p_accept': accept},
    );
  }

  @override
  Future<void> cancelSwap(String swapId) async {
    await _client.rpc('cancel_swap', params: {'p_swap': swapId});
  }

  @override
  Future<void> decideSwap(
    String swapId,
    bool approve, {
    String? comment,
  }) async {
    await _client.rpc(
      'decide_swap',
      params: {'p_swap': swapId, 'p_approve': approve, 'p_comment': comment},
    );
  }

  @override
  Future<List<SwapRequestView>> swaps(
    String groupId, {
    required bool inbox,
  }) async => _rows(
    await _client.rpc(
      'list_swap_requests',
      params: {'p_group': groupId, 'p_scope': inbox ? 'inbox' : 'mine'},
    ),
  ).map(SwapRequestView.fromJson).toList();

  @override
  Future<List<ScheduleRevision>> revisions(String scheduleId) async => _rows(
    await _client.rpc(
      'list_schedule_revisions',
      params: {'p_schedule': scheduleId},
    ),
  ).map(ScheduleRevision.fromJson).toList();
}

final insightsApiProvider = Provider<InsightsApi>(
  (ref) => SupabaseInsightsApi(ref.watch(supabaseClientProvider)),
);

final unscheduledProvider = FutureProvider.autoDispose
    .family<List<UnscheduledMember>, String>(
      (ref, scheduleId) =>
          ref.watch(insightsApiProvider).unscheduled(scheduleId),
    );

/// Key: group id, user id and the number of days back from today.
final memberStatsProvider = FutureProvider.autoDispose
    .family<MemberStats, ({String groupId, String userId, int days})>((ref, k) {
      final now = DateTime.now();
      final to = DateTime.utc(now.year, now.month, now.day);
      return ref
          .watch(insightsApiProvider)
          .memberStats(
            k.groupId,
            k.userId,
            to.subtract(Duration(days: k.days - 1)),
            to,
          );
    });

final groupStatsProvider = FutureProvider.autoDispose
    .family<List<MemberStatsRow>, ({String groupId, int days})>((ref, k) {
      final now = DateTime.now();
      final to = DateTime.utc(now.year, now.month, now.day);
      return ref
          .watch(insightsApiProvider)
          .groupStats(k.groupId, to.subtract(Duration(days: k.days - 1)), to);
    });

final swapsProvider = FutureProvider.autoDispose
    .family<List<SwapRequestView>, ({String groupId, bool inbox})>(
      (ref, k) =>
          ref.watch(insightsApiProvider).swaps(k.groupId, inbox: k.inbox),
    );

final revisionsProvider = FutureProvider.autoDispose
    .family<List<ScheduleRevision>, String>(
      (ref, scheduleId) => ref.watch(insightsApiProvider).revisions(scheduleId),
    );
