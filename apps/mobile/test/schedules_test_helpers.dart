import 'package:dutylink/features/schedules/schedules_api.dart';
import 'package:dutylink/features/schedules/schedules_models.dart';

/// In-memory stand-in for the schedule functions of the server. It applies simple
/// assign/remove/lock/swap batches and hands back the inverse, like the real thing.
class FakeSchedulesApi implements SchedulesApi {
  FakeSchedulesApi(this.current);

  ScheduleBoard current;
  List<ScheduleSummary> list = [];
  List<Candidate> candidateList = [];
  String? lastCandidateGroup;
  final calls = <String>[];
  final applied = <List<Map<String, dynamic>>>[];
  final reasons = <String?>[];

  /// Make the next apply ask for a reason (the server found problems).
  List<Map<String, dynamic>>? problemsOnce;
  Object? lockError;
  var revision = 0;

  BoardSlot _slot(String id) => current.slots.firstWhere((s) => s.id == id);

  Map<String, dynamic> _stateOf(BoardSlot s) => {
    'op': 'set',
    'slot': s.id,
    'user': s.userId,
    'locked': s.locked,
    if (s.userId != null) 'source': s.source ?? 'MANUAL',
  };

  BoardSlot _with(
    BoardSlot s, {
    String? userId,
    bool clearUser = false,
    bool? locked,
  }) => BoardSlot(
    id: s.id,
    dutyName: s.dutyName,
    dutyColor: s.dutyColor,
    postName: s.postName,
    shiftName: s.shiftName,
    date: s.date,
    unit: s.unit,
    startsAt: s.startsAt,
    endsAt: s.endsAt,
    startLocal: s.startLocal,
    endLocal: s.endLocal,
    locked: locked ?? s.locked,
    needsReplacement: s.needsReplacement,
    userId: clearUser ? null : (userId ?? s.userId),
    userName: clearUser ? null : (userId != null ? 'User $userId' : s.userName),
    source: clearUser ? null : s.source,
  );

  @override
  Future<List<ScheduleSummary>> schedules(String groupId) async => list;

  @override
  Future<String> createSchedule(
    String groupId, {
    required String name,
    required List<String> dutyIds,
    required String period,
    required DateTime start,
  }) async {
    calls.add(
      'create:$name:${dutyIds.join(",")}:$period:${start.toIso8601String().substring(0, 10)}',
    );
    return 's-new';
  }

  @override
  Future<ScheduleBoard> board(String id) async => current;

  @override
  Future<List<Candidate>> candidates(String slotId, {String? groupId}) async {
    calls.add('candidates:$slotId');
    lastCandidateGroup = groupId;
    return candidateList;
  }

  @override
  Future<ApplyResult> apply(
    String scheduleId,
    List<Map<String, dynamic>> ops, {
    String? overrideReason,
  }) async {
    calls.add('apply:${ops.map((o) => o['op']).join("+")}');
    if (problemsOnce != null && overrideReason == null) {
      final p = problemsOnce!;
      problemsOnce = null;
      return ApplyResult(applied: false, problems: p);
    }
    applied.add(ops);
    reasons.add(overrideReason);
    final inverse = <Map<String, dynamic>>[];
    final slots = [...current.slots];
    for (final op in ops) {
      switch (op['op']) {
        case 'assign':
          final s = _slot(op['slot'] as String);
          inverse.add(_stateOf(s));
          slots[slots.indexWhere((x) => x.id == s.id)] = _with(
            s,
            userId: op['user'] as String,
          );
        case 'remove':
          final s = _slot(op['slot'] as String);
          inverse.add(_stateOf(s));
          slots[slots.indexWhere((x) => x.id == s.id)] = _with(
            s,
            clearUser: true,
          );
        case 'lock':
        case 'unlock':
          final s = _slot(op['slot'] as String);
          inverse.add(_stateOf(s));
          slots[slots.indexWhere((x) => x.id == s.id)] = _with(
            s,
            locked: op['op'] == 'lock',
          );
        case 'swap':
          final a = _slot(op['a'] as String);
          final b = _slot(op['b'] as String);
          inverse.add(_stateOf(a));
          inverse.add(_stateOf(b));
          slots[slots.indexWhere((x) => x.id == a.id)] = b.filled
              ? _with(a, userId: b.userId)
              : _with(a, clearUser: true);
          slots[slots.indexWhere((x) => x.id == b.id)] = a.filled
              ? _with(b, userId: a.userId)
              : _with(b, clearUser: true);
        case 'set':
          final s = _slot(op['slot'] as String);
          inverse.add(_stateOf(s));
          final u = op['user'] as String?;
          slots[slots.indexWhere((x) => x.id == s.id)] = _with(
            s,
            userId: u,
            clearUser: u == null,
            locked: op['locked'] as bool?,
          );
      }
    }
    current = ScheduleBoard(
      id: current.id,
      groupId: current.groupId,
      name: current.name,
      status: current.status,
      periodType: current.periodType,
      startDate: current.startDate,
      endDate: current.endDate,
      revision: ++revision,
      timezone: current.timezone,
      slots: slots,
      lockedByName: current.lockedByName,
      lockedByMe: current.lockedByMe,
    );
    return ApplyResult(applied: true, inverse: inverse);
  }

  AutoFillResult? autoFillResult;
  bool? lastOnlyEmpty;
  List<DateTime> lastDates = const [];

  @override
  Future<AutoFillResult> autoFill(
    String scheduleId, {
    bool onlyEmpty = true,
    List<DateTime> dates = const [],
  }) async {
    calls.add('autofill');
    lastOnlyEmpty = onlyEmpty;
    lastDates = dates;
    // Fill every open, unlocked slot (on the chosen days) with a made-up person.
    final ops = <Map<String, dynamic>>[];
    var n = 0;
    for (final s in current.slots) {
      final dayOk = dates.isEmpty || dates.contains(s.date);
      if (!s.filled && !s.locked && dayOk) {
        ops.add({'op': 'assign', 'slot': s.id, 'user': 'auto${++n}'});
      }
    }
    final r = await apply(scheduleId, ops, overrideReason: 'Auto-fill');
    return autoFillResult ??
        AutoFillResult(
          filled: n,
          kept: current.slots.where((s) => s.filled).length - n,
          considered: n,
          inverse: r.inverse,
        );
  }

  @override
  Future<void> acquireLock(String scheduleId) async {
    calls.add('lock');
    if (lockError != null) throw lockError!;
  }

  @override
  Future<void> releaseLock(String scheduleId) async => calls.add('release');

  final stakeholders = <String>[];

  @override
  Future<void> addStakeholders(String scheduleId, List<String> groupIds) async {
    calls.add('stakeholders:$scheduleId:${groupIds.join("+")}');
    stakeholders.addAll(groupIds);
  }

  @override
  Future<void> removeStakeholder(String scheduleId, String groupId) async =>
      calls.add('unstakeholder:$scheduleId:$groupId');

  @override
  Future<void> deleteSchedule(String scheduleId) async {
    calls.add('delete:$scheduleId');
    list = list.where((s) => s.id != scheduleId).toList();
  }

  @override
  Future<void> archiveSchedule(String scheduleId) async =>
      calls.add('archive:$scheduleId');

  // Joint scheduling
  JointPreview? previewResult;
  JoinResult joinResult = const JoinResult('JOINED', 's1');

  @override
  Future<String> enableJoint(String scheduleId) async {
    calls.add('enableJoint:$scheduleId');
    return 'MRT-4827';
  }

  @override
  Future<void> setJointOptions(
    String scheduleId, {
    DateTime? expiresAt,
    required bool requireApproval,
  }) async => calls.add('options:$requireApproval');

  @override
  Future<String> regenerateJointCode(String scheduleId) async {
    calls.add('regenerate');
    return 'KLM-2345';
  }

  @override
  Future<JointPreview?> previewJoint(String code, String groupId) async {
    calls.add('preview:$code:$groupId');
    return previewResult;
  }

  @override
  Future<JoinResult> joinJoint(String code, String groupId) async {
    calls.add('join:$code:$groupId');
    return joinResult;
  }

  @override
  Future<void> decideJoin(
    String scheduleId,
    String groupId,
    bool approve,
  ) async => calls.add('decide:$groupId:$approve');

  @override
  Future<void> leaveJoint(String scheduleId, String groupId) async =>
      calls.add('leave:$groupId');

  @override
  Future<void> setGroupReady(
    String scheduleId,
    String groupId,
    bool ready,
  ) async => calls.add('ready:$groupId:$ready');

  @override
  Future<int> finalizeJoint(String scheduleId) async {
    calls.add('finalize');
    return 0;
  }

  @override
  Future<void> reopenJoint(String scheduleId) async => calls.add('reopen');

  @override
  Future<int> shareJoint(String scheduleId, String groupId) async {
    calls.add('shareJoint:$groupId');
    return 3;
  }
}
