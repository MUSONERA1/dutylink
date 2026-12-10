import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/offline.dart';
import '../../core/supabase_providers.dart';
import '../duties/routine.dart';

class ChecklistItem {
  const ChecklistItem({required this.id, required this.text});

  final String id;
  final String text;

  factory ChecklistItem.fromJson(Map<String, dynamic> j) =>
      ChecklistItem(id: j['id'] as String, text: j['text'] as String);
}

/// A task of a group: a saved template (once or routine) with its assignment rule.
class TaskView {
  const TaskView({
    required this.id,
    required this.title,
    required this.timing,
    required this.startDate,
    required this.assignMode,
    required this.active,
    this.description,
    this.location,
    this.priority = 'NORMAL',
    this.checklist = const [],
    this.endDate,
    this.startTime,
    this.endTime,
    this.dueTime,
    this.rrule,
    this.assigneeIds = const [],
    this.rotationPool = const [],
    this.postId,
    this.shiftId,
    this.notifyCreator = false,
    this.doneCount,
    this.pendingCount,
    this.overdueCount,
  });

  final String id;
  final String title;
  final String? description;
  final String? location;

  /// NORMAL or HIGH.
  final String priority;
  final List<ChecklistItem> checklist;

  /// ONCE or ROUTINE.
  final String timing;
  final DateTime startDate;
  final DateTime? endDate;
  final String? startTime;
  final String? endTime;
  final String? dueTime;
  final String? rrule;

  /// FIXED, ROTATE or POST_SHIFT.
  final String assignMode;
  final List<String> assigneeIds;
  final List<String> rotationPool;
  final String? postId;
  final String? shiftId;
  final bool notifyCreator;
  final bool active;

  /// Only leaders get the progress numbers.
  final int? doneCount;
  final int? pendingCount;
  final int? overdueCount;

  bool get isRoutine => timing == 'ROUTINE';
  bool get isHigh => priority == 'HIGH';

  factory TaskView.fromJson(Map<String, dynamic> j) => TaskView(
    id: j['id'] as String,
    title: j['title'] as String,
    description: j['description'] as String?,
    location: j['location'] as String?,
    priority: (j['priority'] as String?) ?? 'NORMAL',
    checklist: ((j['checklist'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(ChecklistItem.fromJson)
        .toList(),
    timing: j['timing'] as String,
    startDate: parseDay(j['start_date'] as String),
    endDate: j['end_date'] == null ? null : parseDay(j['end_date'] as String),
    startTime: _hhmm(j['start_time']),
    endTime: _hhmm(j['end_time']),
    dueTime: _hhmm(j['due_time']),
    rrule: j['rrule'] as String?,
    assignMode: j['assign_mode'] as String,
    assigneeIds: ((j['assignee_ids'] as List?) ?? const []).cast<String>(),
    rotationPool: ((j['rotation_pool'] as List?) ?? const []).cast<String>(),
    postId: j['post_id'] as String?,
    shiftId: j['shift_id'] as String?,
    notifyCreator: (j['notify_creator'] as bool?) ?? false,
    active: (j['active'] as bool?) ?? true,
    doneCount: (j['done_count'] as num?)?.toInt(),
    pendingCount: (j['pending_count'] as num?)?.toInt(),
    overdueCount: (j['overdue_count'] as num?)?.toInt(),
  );
}

String? _hhmm(Object? v) => v == null ? null : (v as String).substring(0, 5);

/// What the task editor sends.
class TaskDraft {
  const TaskDraft({
    required this.title,
    required this.timing,
    required this.start,
    required this.mode,
    this.description,
    this.location,
    this.priority = 'NORMAL',
    this.checklist = const [],
    this.end,
    this.startTime,
    this.endTime,
    this.dueTime,
    this.rrule,
    this.assignees = const [],
    this.pool = const [],
    this.postId,
    this.shiftId,
    this.notifyCreator = false,
  });

  final String title;
  final String? description;
  final String? location;
  final String priority;
  final List<String> checklist;
  final String timing;
  final DateTime start;
  final DateTime? end;
  final String? startTime;
  final String? endTime;
  final String? dueTime;
  final String? rrule;
  final String mode;
  final List<String> assignees;
  final List<String> pool;
  final String? postId;
  final String? shiftId;
  final bool notifyCreator;
}

/// One day of a task for one person ("My Tasks").
class TaskOccurrence {
  const TaskOccurrence({
    required this.id,
    required this.taskId,
    required this.groupId,
    required this.groupName,
    required this.title,
    required this.priority,
    required this.checklist,
    required this.date,
    required this.dueAt,
    required this.dueLocal,
    required this.status,
    required this.isOverdue,
    this.description,
    this.location,
    this.checklistState = const [],
    this.note,
    this.photoPath,
    this.accepted = false,
  });

  final String id;
  final String taskId;
  final String groupId;
  final String groupName;
  final String title;
  final String? description;
  final String? location;
  final String priority;
  final List<ChecklistItem> checklist;
  final DateTime date;
  final DateTime dueAt;
  final String dueLocal;

  /// PENDING, OVERDUE or DONE.
  final String status;
  final bool isOverdue;
  final List<String> checklistState;
  final String? note;
  final String? photoPath;

  /// The person accepted this day of the task.
  final bool accepted;

  bool get done => status == 'DONE';
  bool get isHigh => priority == 'HIGH';

  factory TaskOccurrence.fromJson(Map<String, dynamic> j) => TaskOccurrence(
    id: j['id'] as String,
    taskId: j['task_id'] as String,
    groupId: j['group_id'] as String,
    groupName: j['group_name'] as String,
    title: j['title'] as String,
    description: j['description'] as String?,
    location: j['location'] as String?,
    priority: (j['priority'] as String?) ?? 'NORMAL',
    checklist: ((j['checklist'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(ChecklistItem.fromJson)
        .toList(),
    date: parseDay(j['occ_date'] as String),
    dueAt: DateTime.parse(j['due_at'] as String),
    dueLocal: (j['due_local'] as String?) ?? '',
    status: j['status'] as String,
    isOverdue: (j['is_overdue'] as bool?) ?? false,
    checklistState: ((j['checklist_state'] as List?) ?? const [])
        .cast<String>(),
    note: j['note'] as String?,
    photoPath: j['photo_path'] as String?,
    accepted: j['accepted_at'] != null,
  );
}

/// The progress of one task: every occurrence and a summary per member.
class TaskProgress {
  const TaskProgress({
    required this.title,
    required this.occurrences,
    required this.members,
  });

  final String title;
  final List<ProgressOccurrence> occurrences;
  final List<ProgressMember> members;

  factory TaskProgress.fromJson(Map<String, dynamic> j) => TaskProgress(
    title: j['task'] as String,
    occurrences: ((j['occurrences'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(ProgressOccurrence.fromJson)
        .toList(),
    members: ((j['members'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(ProgressMember.fromJson)
        .toList(),
  );
}

class ProgressOccurrence {
  const ProgressOccurrence({
    required this.id,
    required this.date,
    required this.status,
    required this.overdue,
    required this.needsReassign,
    this.assigneeId,
    this.assignee,
    this.note,
  });

  final String id;
  final DateTime date;
  final String? assigneeId;
  final String? assignee;
  final String status;
  final bool overdue;
  final bool needsReassign;
  final String? note;

  factory ProgressOccurrence.fromJson(Map<String, dynamic> j) =>
      ProgressOccurrence(
        id: j['id'] as String,
        date: parseDay(j['date'] as String),
        assigneeId: j['assignee_id'] as String?,
        assignee: j['assignee'] as String?,
        status: j['status'] as String,
        overdue: (j['overdue'] as bool?) ?? false,
        needsReassign: (j['needs_reassign'] as bool?) ?? false,
        note: j['note'] as String?,
      );
}

class ProgressMember {
  const ProgressMember({
    required this.userId,
    required this.name,
    required this.done,
    required this.pending,
    required this.overdue,
  });

  final String userId;
  final String name;
  final int done;
  final int pending;
  final int overdue;

  factory ProgressMember.fromJson(Map<String, dynamic> j) => ProgressMember(
    userId: j['user_id'] as String,
    name: j['name'] as String,
    done: (j['done'] as num).toInt(),
    pending: (j['pending'] as num).toInt(),
    overdue: (j['overdue'] as num).toInt(),
  );
}

/// A person placed on a day of a task.
typedef TaskDayPerson = ({
  String id,
  String name,
  String status,

  /// Told about it (shared with the people).
  bool sent,

  /// Posted in the group chat.
  bool group,

  /// The person accepted it.
  bool accepted,
});

/// One day of a task and the people placed on it.
class TaskDay {
  const TaskDay({required this.day, required this.people});

  factory TaskDay.fromJson(Map<String, dynamic> j) => TaskDay(
    day: parseDay(j['day'] as String),
    people: ((j['users'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (u) => (
            id: u['id'] as String,
            name: u['name'] as String,
            status: (u['status'] as String?) ?? 'PENDING',
            sent: u['sent'] == true,
            group: u['group'] == true,
            accepted: u['accepted'] == true,
          ),
        )
        .toList(),
  );

  final DateTime day;
  final List<TaskDayPerson> people;
}

/// A task that has people assigned, and where it stands: sent to the people, shared with the
/// group, accepted by the people.
class TaskAssignment {
  const TaskAssignment({
    required this.taskId,
    required this.title,
    required this.timing,
    required this.firstDay,
    required this.lastDay,
    required this.days,
    required this.total,
    required this.sent,
    required this.sharedGroup,
    required this.accepted,
    required this.done,
    required this.people,
    this.rrule,
  });

  factory TaskAssignment.fromJson(Map<String, dynamic> j) => TaskAssignment(
    taskId: j['task_id'] as String,
    title: j['title'] as String,
    timing: j['timing'] as String,
    rrule: j['rrule'] as String?,
    firstDay: parseDay(j['first_day'] as String),
    lastDay: parseDay(j['last_day'] as String),
    days: (j['days'] as num).toInt(),
    total: (j['total'] as num).toInt(),
    sent: (j['sent'] as num).toInt(),
    sharedGroup: (j['shared_group'] as num).toInt(),
    accepted: (j['accepted'] as num).toInt(),
    done: (j['done'] as num).toInt(),
    people: ((j['people'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (p) => (
            id: p['id'] as String,
            name: p['name'] as String,
            total: (p['total'] as num).toInt(),
            accepted: (p['accepted'] as num).toInt(),
            sent: (p['sent'] as num).toInt(),
          ),
        )
        .toList(),
  );

  final String taskId;
  final String title;
  final String timing;
  final String? rrule;
  final DateTime firstDay;
  final DateTime lastDay;

  /// Distinct days with somebody assigned, and the places (a day with two people counts twice).
  final int days;
  final int total;
  final int sent;
  final int sharedGroup;
  final int accepted;
  final int done;
  final List<({String id, String name, int total, int accepted, int sent})>
  people;

  bool get isRoutine => timing == 'ROUTINE';
  bool get anySent => sent > 0;
  bool get anySharedGroup => sharedGroup > 0;
  bool get shared => anySent || anySharedGroup;
  bool get allAccepted => total > 0 && accepted >= total;
}

/// The people chosen for one day, before it is saved.
typedef DayPeople = ({DateTime day, List<String> people});

abstract class TasksApi {
  /// The tasks that have people assigned (from last week on) with their status.
  Future<List<TaskAssignment>> assignments(String groupId);

  /// The person accepts their days of a task.
  Future<void> accept(String taskId, DateTime from, DateTime to);

  /// Takes a task day I accepted or finished off my list (the giver keeps it).
  Future<void> hide(String occurrenceId);

  /// The days of a task in a period (a routine's days, or the one day of a one-time task).
  Future<List<TaskDay>> days(String taskId, DateTime from, DateTime to);

  /// Saves who does the task on each given day.
  Future<void> saveDays(String taskId, List<DayPeople> days);

  /// A suggestion of fair turns for a period. Nothing is saved.
  Future<List<DayPeople>> suggest(
    String taskId,
    DateTime from,
    DateTime to, {
    int perDay = 1,
  });

  /// Shares the saved days with the group chat, with each person, or both.
  Future<void> share(
    String taskId,
    DateTime from,
    DateTime to, {
    required bool group,
    required bool people,
  });

  Future<List<TaskView>> tasks(String groupId);
  Future<String> create(String groupId, TaskDraft draft);
  Future<void> update(String taskId, TaskDraft draft);
  Future<void> setActive(String taskId, bool active);
  Future<void> delete(String taskId);
  Future<List<TaskOccurrence>> myTasks(DateTime from, DateTime to);
  Future<void> complete(
    String occurrenceId, {
    required List<String> checked,
    String? note,
    String? photoPath,
  });
  Future<void> reopen(String occurrenceId);
  Future<void> reassign(String occurrenceId, String userId);
  Future<TaskProgress> progress(String taskId);
  Future<String> uploadPhoto(String groupId, String userId, Uint8List bytes);
}

class SupabaseTasksApi implements TasksApi {
  SupabaseTasksApi(this._client, [this._cache, this._outbox]);

  final SupabaseClient _client;
  final CachingRpc? _cache;

  /// Completions made without a network wait here and are sent later.
  final Outbox? _outbox;

  List<Map<String, dynamic>> _rows(dynamic d) =>
      (d as List).cast<Map<String, dynamic>>();

  @override
  Future<List<TaskAssignment>> assignments(String groupId) async => _rows(
    await _client.rpc('list_task_assignments', params: {'p_group': groupId}),
  ).map(TaskAssignment.fromJson).toList();

  @override
  Future<void> hide(String occurrenceId) async {
    await _client.rpc('hide_my_task', params: {'p_occurrence': occurrenceId});
  }

  @override
  Future<void> accept(String taskId, DateTime from, DateTime to) async {
    await _client.rpc(
      'accept_task_days',
      params: {'p_task': taskId, 'p_from': isoDay(from), 'p_to': isoDay(to)},
    );
  }

  @override
  Future<List<TaskDay>> days(String taskId, DateTime from, DateTime to) async =>
      _rows(
        await _client.rpc(
          'task_days',
          params: {
            'p_task': taskId,
            'p_from': isoDay(from),
            'p_to': isoDay(to),
          },
        ),
      ).map(TaskDay.fromJson).toList();

  @override
  Future<void> saveDays(String taskId, List<DayPeople> days) async {
    await _client.rpc(
      'save_task_days',
      params: {
        'p_task': taskId,
        'p_days': [
          for (final d in days) {'date': isoDay(d.day), 'users': d.people},
        ],
      },
    );
  }

  @override
  Future<List<DayPeople>> suggest(
    String taskId,
    DateTime from,
    DateTime to, {
    int perDay = 1,
  }) async {
    final r =
        await _client.rpc(
              'suggest_task_days',
              params: {
                'p_task': taskId,
                'p_from': isoDay(from),
                'p_to': isoDay(to),
                'p_per_day': perDay,
              },
            )
            as List;
    return [
      for (final e in r.cast<Map<String, dynamic>>())
        (
          day: parseDay(e['date'] as String),
          people: (e['users'] as List).cast<String>(),
        ),
    ];
  }

  @override
  Future<void> share(
    String taskId,
    DateTime from,
    DateTime to, {
    required bool group,
    required bool people,
  }) async {
    await _client.rpc(
      'share_task_days',
      params: {
        'p_task': taskId,
        'p_from': isoDay(from),
        'p_to': isoDay(to),
        'p_group': group,
        'p_people': people,
      },
    );
  }

  @override
  Future<List<TaskView>> tasks(String groupId) async => _rows(
    await _client.rpc('list_tasks', params: {'p_group': groupId}),
  ).map(TaskView.fromJson).toList();

  List<Map<String, String>> _checklist(List<String> items) => [
    for (final t in items)
      if (t.trim().isNotEmpty) {'text': t.trim()},
  ];

  String? _day(DateTime? d) => d == null ? null : isoDay(d);

  @override
  Future<String> create(String groupId, TaskDraft d) async =>
      await _client.rpc(
            'create_task',
            params: {
              'p_group': groupId,
              'p_title': d.title,
              'p_description': d.description,
              'p_location': d.location,
              'p_priority': d.priority,
              'p_checklist': _checklist(d.checklist),
              'p_timing': d.timing,
              'p_start': _day(d.start),
              'p_end': _day(d.end),
              'p_start_time': d.startTime,
              'p_end_time': d.endTime,
              'p_due_time': d.dueTime,
              'p_rrule': d.rrule,
              'p_mode': d.mode,
              'p_assignees': d.assignees,
              'p_pool': d.pool,
              'p_post': d.postId,
              'p_shift': d.shiftId,
              'p_notify_creator': d.notifyCreator,
            },
          )
          as String;

  @override
  Future<void> update(String taskId, TaskDraft d) async {
    await _client.rpc(
      'update_task',
      params: {
        'p_task': taskId,
        'p_title': d.title,
        'p_description': d.description,
        'p_location': d.location,
        'p_priority': d.priority,
        'p_checklist': _checklist(d.checklist),
        'p_start': _day(d.start),
        'p_end': _day(d.end),
        'p_start_time': d.startTime,
        'p_end_time': d.endTime,
        'p_due_time': d.dueTime,
        'p_rrule': d.rrule,
        'p_mode': d.mode,
        'p_assignees': d.assignees,
        'p_pool': d.pool,
        'p_post': d.postId,
        'p_shift': d.shiftId,
        'p_notify_creator': d.notifyCreator,
      },
    );
  }

  @override
  Future<void> setActive(String taskId, bool active) async {
    await _client.rpc(
      'set_task_active',
      params: {'p_task': taskId, 'p_active': active},
    );
  }

  @override
  Future<void> delete(String taskId) async {
    await _client.rpc('delete_task', params: {'p_task': taskId});
  }

  @override
  Future<List<TaskOccurrence>> myTasks(DateTime from, DateTime to) async {
    await _flushOutbox();
    final params = {'p_from': isoDay(from), 'p_to': isoDay(to)};
    final cache = _cache;
    return _rows(
      cache != null
          ? await cache.call(
              'my_tasks:${params['p_from']}:${params['p_to']}',
              'my_tasks',
              params: params,
            )
          : await _client.rpc('my_tasks', params: params),
    ).map(TaskOccurrence.fromJson).toList();
  }

  Future<void> _flushOutbox() async {
    final box = _outbox;
    if (box == null) return;
    await box.flush((e) async {
      await _client.rpc(
        'complete_task_occurrence',
        params: {
          'p_occurrence': e['occurrence'],
          'p_checked': e['checked'],
          'p_note': e['note'],
          'p_photo_path': e['photo'],
        },
      );
    });
  }

  @override
  Future<void> complete(
    String occurrenceId, {
    required List<String> checked,
    String? note,
    String? photoPath,
  }) async {
    try {
      await _client.rpc(
        'complete_task_occurrence',
        params: {
          'p_occurrence': occurrenceId,
          'p_checked': checked,
          'p_note': note,
          'p_photo_path': photoPath,
        },
      );
    } catch (e) {
      final box = _outbox;
      if (box == null || !isNetworkError(e)) rethrow;
      // No network: keep it and send it when the connection is back.
      await box.add({
        'kind': 'complete',
        'occurrence': occurrenceId,
        'checked': checked,
        'note': note,
        'photo': photoPath,
      });
    }
  }

  @override
  Future<void> reopen(String occurrenceId) async {
    await _client.rpc(
      'reopen_task_occurrence',
      params: {'p_occurrence': occurrenceId},
    );
  }

  @override
  Future<void> reassign(String occurrenceId, String userId) async {
    await _client.rpc(
      'reassign_task_occurrence',
      params: {'p_occurrence': occurrenceId, 'p_user': userId},
    );
  }

  @override
  Future<TaskProgress> progress(String taskId) async => TaskProgress.fromJson(
    await _client.rpc('task_progress', params: {'p_task': taskId})
        as Map<String, dynamic>,
  );

  @override
  Future<String> uploadPhoto(
    String groupId,
    String userId,
    Uint8List bytes,
  ) async {
    final path =
        '$groupId/photos/$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _client.storage
        .from('task-files')
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return path;
  }
}

final tasksApiProvider = Provider<TasksApi>(
  (ref) => SupabaseTasksApi(
    ref.watch(supabaseClientProvider),
    ref.watch(cachingRpcProvider),
    ref.watch(outboxProvider),
  ),
);

final tasksProvider = FutureProvider.autoDispose.family<List<TaskView>, String>(
  (ref, groupId) => ref.watch(tasksApiProvider).tasks(groupId),
);

/// My task occurrences between two days (ISO dates).
final myTasksProvider = FutureProvider.autoDispose
    .family<List<TaskOccurrence>, ({String from, String to})>(
      (ref, r) =>
          ref.watch(tasksApiProvider).myTasks(parseDay(r.from), parseDay(r.to)),
    );

final taskProgressProvider = FutureProvider.autoDispose
    .family<TaskProgress, String>(
      (ref, taskId) => ref.watch(tasksApiProvider).progress(taskId),
    );

final taskAssignmentsProvider = FutureProvider.autoDispose
    .family<List<TaskAssignment>, String>(
      (ref, groupId) => ref.watch(tasksApiProvider).assignments(groupId),
    );
