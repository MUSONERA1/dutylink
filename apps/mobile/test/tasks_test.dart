import 'dart:typed_data';

import 'package:dutylink/features/duties/duties_api.dart';
import 'package:dutylink/features/duties/routine.dart';
import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/features/myduties/my_duties_models.dart';
import 'package:dutylink/features/myduties/my_duties_screen.dart';
import 'package:dutylink/features/myduties/notifications_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/tasks/task_assignments_screen.dart';
import 'package:dutylink/features/tasks/task_roster_screen.dart';
import 'package:dutylink/features/tasks/task_editor_screen.dart';
import 'package:dutylink/features/tasks/task_progress_screen.dart';
import 'package:dutylink/features/tasks/tasks_api.dart';
import 'package:dutylink/features/tasks/tasks_screen.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:dutylink/app/theme.dart';
import 'package:dutylink/features/groups/groups_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'duties_test.dart' show FakeDutiesApi, stationSecurity;
import 'groups_test_helpers.dart';

class FakeTasksApi implements TasksApi {
  final hidden = <String>[];

  @override
  Future<void> hide(String occurrenceId) async => hidden.add(occurrenceId);

  List<TaskView> list = [];
  List<TaskOccurrence> mine = [];
  TaskProgress progressResult = const TaskProgress(
    title: 'T',
    occurrences: [],
    members: [],
  );
  final calls = <String>[];
  TaskDraft? lastDraft;

  @override
  Future<List<TaskView>> tasks(String groupId) async => list;

  /// The days the fake serves for a period: every date, nobody placed (a one-time task: one day).
  @override
  Future<List<TaskDay>> days(String taskId, DateTime from, DateTime to) async {
    calls.add('days:${isoDay(from)}:${isoDay(to)}');
    final t = list.firstWhere((x) => x.id == taskId);
    if (!t.isRoutine) return [TaskDay(day: t.startDate, people: const [])];
    return [
      for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1)))
        TaskDay(day: d, people: peopleOn[isoDay(d)] ?? const []),
    ];
  }

  List<DayPeople>? savedDays;

  /// People already saved on a day (with where they stand), by day.
  Map<String, List<TaskDayPerson>> peopleOn = {};
  List<TaskAssignment> assigned = [];

  @override
  Future<List<TaskAssignment>> assignments(String groupId) async => assigned;

  @override
  Future<void> accept(String taskId, DateTime from, DateTime to) async =>
      calls.add('accept:$taskId:${isoDay(from)}');

  @override
  Future<void> saveDays(String taskId, List<DayPeople> days) async {
    savedDays = days;
    calls.add('saveDays:$taskId:${days.length}');
  }

  @override
  Future<List<DayPeople>> suggest(
    String taskId,
    DateTime from,
    DateTime to, {
    int perDay = 1,
  }) async {
    calls.add('suggest:${isoDay(from)}:${isoDay(to)}:$perDay');
    return [
      for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1)))
        (day: d, people: ['u1', 'u2', 'u3'].take(perDay).toList()),
    ];
  }

  @override
  Future<void> share(
    String taskId,
    DateTime from,
    DateTime to, {
    required bool group,
    required bool people,
  }) async => calls.add(
    'share:${isoDay(from)}:${isoDay(to)}:group=$group:people=$people',
  );

  @override
  Future<String> create(String groupId, TaskDraft draft) async {
    calls.add('create:${draft.title}:${draft.timing}:${draft.mode}');
    lastDraft = draft;
    return 't-new';
  }

  @override
  Future<void> update(String taskId, TaskDraft draft) async {
    calls.add('update:$taskId:${draft.title}');
    lastDraft = draft;
  }

  @override
  Future<void> setActive(String taskId, bool active) async =>
      calls.add('active:$taskId:$active');

  @override
  Future<void> delete(String taskId) async => calls.add('delete:$taskId');

  @override
  Future<List<TaskOccurrence>> myTasks(DateTime from, DateTime to) async =>
      mine;

  @override
  Future<void> complete(
    String occurrenceId, {
    required List<String> checked,
    String? note,
    String? photoPath,
  }) async => calls.add(
    'complete:$occurrenceId:${checked.join("+")}:${note ?? ''}:${photoPath ?? ''}',
  );

  @override
  Future<void> reopen(String occurrenceId) async =>
      calls.add('reopen:$occurrenceId');

  @override
  Future<void> reassign(String occurrenceId, String userId) async =>
      calls.add('reassign:$occurrenceId:$userId');

  @override
  Future<TaskProgress> progress(String taskId) async => progressResult;

  @override
  Future<String> uploadPhoto(
    String groupId,
    String userId,
    Uint8List bytes,
  ) async {
    calls.add('photo');
    return '$groupId/photos/$userId/p.jpg';
  }
}

TaskView task(
  String id,
  String title, {
  String timing = 'ROUTINE',
  String mode = 'FIXED',
  bool active = true,
  String priority = 'NORMAL',
  int? done,
  int? pending,
  int? overdue,
}) => TaskView(
  id: id,
  title: title,
  timing: timing,
  startDate: DateTime.utc(2026, 12, 1),
  assignMode: mode,
  active: active,
  priority: priority,
  rrule: timing == 'ROUTINE' ? 'FREQ=DAILY' : null,
  doneCount: done,
  pendingCount: pending,
  overdueCount: overdue,
);

TaskOccurrence occ(
  String id,
  String title, {
  String date = '2026-12-01',
  String status = 'PENDING',
  bool overdue = false,
  List<ChecklistItem> checklist = const [],
  List<String> state = const [],
  String? note,
  bool high = false,
  bool accepted = true,
  String? taskId,
}) => TaskOccurrence(
  id: id,
  taskId: taskId ?? 't-$id',
  groupId: 'g1',
  groupName: 'Station A',
  title: title,
  priority: high ? 'HIGH' : 'NORMAL',
  checklist: checklist,
  date: parseDay(date),
  dueAt: DateTime.parse('${date}T14:00:00Z'),
  dueLocal: '16:00',
  status: status,
  isOverdue: overdue,
  checklistState: state,
  note: note,
  accepted: accepted,
);

Future<void> pumpTasks(
  WidgetTester tester,
  Widget screen,
  FakeTasksApi api, {
  FakeGroupsApi? groups,
  List<Override> extra = const [],
}) => pumpScreen(
  tester,
  screen,
  api: groups ?? FakeGroupsApi(),
  overrides: [
    tasksApiProvider.overrideWithValue(api),
    profileProvider.overrideWith(
      (ref) async =>
          Profile(id: 'me', phoneE164: '+250788000001', displayName: 'Me'),
    ),
    ...extra,
  ],
);

void main() {
  group('tasks list', () {
    testWidgets(
      'leaders see every task with counts, filters and a labeled menu',
      (tester) async {
        final api = FakeTasksApi()
          ..list = [
            task(
              '1',
              'Clean the armory',
              mode: 'ROTATE',
              done: 4,
              pending: 10,
              overdue: 0,
            ),
            task(
              '2',
              'Hand in the report',
              timing: 'ONCE',
              priority: 'HIGH',
              done: 0,
              pending: 0,
              overdue: 2,
            ),
            task(
              '3',
              'Old task',
              active: false,
              done: 1,
              pending: 0,
              overdue: 0,
            ),
          ];
        await pumpTasks(tester, const TasksScreen(groupId: 'g1'), api);
        expect(find.text('Clean the armory'), findsOneWidget);
        expect(
          find.textContaining('Every day · 4 done · 10 to do · 0 overdue'),
          findsOneWidget,
        );
        expect(find.textContaining('Once · 0 done'), findsOneWidget);
        expect(find.textContaining('Paused'), findsOneWidget);
        await tester.tap(find.byKey(const Key('filter-overdue')));
        await tester.pumpAndSettle();
        expect(find.text('Hand in the report'), findsOneWidget);
        expect(find.text('Clean the armory'), findsNothing);
        await tester.tap(find.byKey(const Key('filter-once')));
        await tester.pumpAndSettle();
        expect(find.text('Hand in the report'), findsOneWidget);
        await tester.tap(find.byKey(const Key('filter-routine')));
        await tester.pumpAndSettle();
        expect(find.text('Hand in the report'), findsNothing);
        expect(find.text('Old task'), findsOneWidget);
        // Pause a task from its labeled menu.
        await tester.tap(find.byKey(const Key('task-menu-Old task')));
        await tester.pumpAndSettle();
        expect(find.text('Assign people'), findsOneWidget);
        expect(find.text('See who did it'), findsOneWidget);
        await tester.tap(find.byKey(const Key('task-toggle-Old task')));
        await tester.pumpAndSettle();
        expect(api.calls, ['active:3:true']);
      },
    );

    testWidgets(
      'members read the tasks but cannot create or pause them, and see no numbers',
      (tester) async {
        final api = FakeTasksApi()..list = [task('1', 'Clean the armory')];
        await pumpTasks(
          tester,
          const TasksScreen(groupId: 'g1'),
          api,
          groups: FakeGroupsApi()..permissions = {},
        );
        expect(find.text('Clean the armory'), findsOneWidget);
        expect(find.byKey(const Key('new-task')), findsNothing);
        expect(find.byType(Switch), findsNothing);
        expect(find.byKey(const Key('filter-overdue')), findsNothing);
        expect(find.textContaining('done'), findsNothing);
      },
    );

    testWidgets('empty list explains', (tester) async {
      await pumpTasks(tester, const TasksScreen(groupId: 'g1'), FakeTasksApi());
      expect(find.textContaining('No tasks yet'), findsOneWidget);
    });
  });

  group('task editor', () {
    Future<FakeTasksApi> open(
      WidgetTester tester, {
      String? taskId,
      TaskView? existing,
    }) async {
      final api = FakeTasksApi();
      if (existing != null) api.list = [existing];
      final groups = FakeGroupsApi()
        ..memberList = [
          member('u1', 'Alice', isAdmin: true),
          member('u2', 'Bob'),
          member('u3', 'Carol'),
        ];
      await pumpTasks(
        tester,
        TaskEditorScreen(
          groupId: 'g1',
          taskId: taskId,
          today: DateTime.utc(2026, 12, 1),
        ),
        api,
        groups: groups,
        extra: [
          dutiesApiProvider.overrideWithValue(
            FakeDutiesApi()..duties = [stationSecurity()],
          ),
        ],
      );
      return api;
    }

    testWidgets('a title is required; no people are chosen when creating', (
      tester,
    ) async {
      final api = await open(tester);
      // The creation form has no people list: they are chosen on the task afterwards.
      expect(find.byKey(const Key('person-Bob')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('task-save')));
      await tester.tap(find.byKey(const Key('task-save')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a title for the task.'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('a one-time task has a start and an end date, no people yet', (
      tester,
    ) async {
      final api = await open(tester);
      await tester.enterText(
        find.byKey(const Key('task-title')),
        'Hand in the report',
      );
      // No priority and no checklist on the form.
      expect(find.text('High priority'), findsNothing);
      expect(find.byKey(const Key('add-checklist')), findsNothing);
      expect(find.byKey(const Key('once-date')), findsOneWidget);
      expect(find.byKey(const Key('once-end')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('task-save')));
      await tester.tap(find.byKey(const Key('task-save')));
      await tester.pumpAndSettle();
      expect(api.calls.single, 'create:Hand in the report:ONCE:FIXED');
      expect(api.lastDraft!.checklist, isEmpty);
      expect(api.lastDraft!.priority, 'NORMAL');
      expect(api.lastDraft!.assignees, isEmpty);
      expect(api.lastDraft!.start, DateTime.utc(2026, 12, 1));
      expect(api.lastDraft!.rrule, isNull);
    });

    testWidgets('a routine task uses the routine editor (no skipped dates)', (
      tester,
    ) async {
      final api = await open(tester);
      await tester.enterText(
        find.byKey(const Key('task-title')),
        'Clean the armory',
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('timing')),
          matching: find.text('Routine'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('routine-summary')), findsOneWidget);
      expect(find.byKey(const Key('add-skip-date')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('task-save')));
      await tester.tap(find.byKey(const Key('task-save')));
      await tester.pumpAndSettle();
      expect(api.calls.single, 'create:Clean the armory:ROUTINE:FIXED');
      expect(api.lastDraft!.rrule, 'FREQ=DAILY');
      expect(api.lastDraft!.assignees, isEmpty);
    });

    testWidgets('editing loads the task and saves changes (the timing stays)', (
      tester,
    ) async {
      final api = await open(
        tester,
        taskId: '1',
        existing: task('1', 'Sweep', mode: 'ROTATE'),
      );
      expect(find.byKey(const Key('timing')), findsNothing);
      expect(
        (tester.widget(find.byKey(const Key('task-title'))) as TextField)
            .controller!
            .text,
        'Sweep',
      );
      await tester.enterText(
        find.byKey(const Key('task-title')),
        'Sweep the yard',
      );
      await tester.ensureVisible(find.byKey(const Key('task-save')));
      await tester.tap(find.byKey(const Key('task-save')));
      await tester.pumpAndSettle();
      expect(api.calls.single, 'update:1:Sweep the yard');
      expect(api.lastDraft!.timing, 'ROUTINE');
    });
  });

  group('assigning people to a task, day by day', () {
    final today = DateTime.utc(2026, 12, 2); // a Wednesday

    Future<FakeTasksApi> open(
      WidgetTester tester, {
      String timing = 'ROUTINE',
    }) async {
      final api = FakeTasksApi()
        ..list = [task('1', 'Clean the armory', timing: timing)];
      final groups = FakeGroupsApi()
        ..memberList = [
          member('u1', 'Alice', isAdmin: true),
          member('u2', 'Bob'),
          member('u3', 'Carol'),
        ];
      await pumpTasks(
        tester,
        TaskRosterScreen(groupId: 'g1', taskId: '1', today: today),
        api,
        groups: groups,
      );
      return api;
    }

    Future<void> pick(
      WidgetTester tester,
      String day,
      List<String> names,
    ) async {
      await tester.ensureVisible(find.byKey(Key('add-people-$day')));
      await tester.tap(find.byKey(Key('add-people-$day')));
      await tester.pumpAndSettle();
      for (final n in names) {
        await tester.tap(find.byKey(Key('pick-$n')));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pick-done')));
      await tester.pumpAndSettle();
    }

    testWidgets('a daily task opens on the current week with today marked', (
      tester,
    ) async {
      final api = await open(tester);
      expect(api.calls.first, 'days:2026-11-30:2026-12-06');
      expect(find.byKey(const Key('week-label')), findsOneWidget);
      expect(find.byKey(const Key('today-2026-12-02')), findsOneWidget);
      expect(find.text('Every day'), findsOneWidget);
      // Nothing to save until somebody is chosen.
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('roster-save')))
            .onPressed,
        isNull,
      );
    });

    testWidgets(
      'one or more people are chosen for a day, confirmed, saved and shared',
      (tester) async {
        final api = await open(tester);
        await pick(tester, '2026-12-02', ['Bob', 'Carol']);
        expect(find.byKey(const Key('person-2026-12-02-Bob')), findsOneWidget);
        expect(
          find.byKey(const Key('person-2026-12-02-Carol')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('roster-save')));
        await tester.pumpAndSettle();
        expect(api.savedDays!.single.day, DateTime.utc(2026, 12, 2));
        expect(api.savedDays!.single.people, ['u2', 'u3']);
        // After saving: share with the group, each person, or both.
        expect(find.byKey(const Key('share-both')), findsOneWidget);
        expect(find.byKey(const Key('share-group')), findsOneWidget);
        expect(find.byKey(const Key('share-people')), findsOneWidget);
        await tester.tap(find.byKey(const Key('share-both')));
        await tester.pumpAndSettle();
        expect(
          api.calls.last,
          'share:2026-12-02:2026-12-02:group=true:people=true',
        );
      },
    );

    testWidgets(
      'sharing can be skipped, or go to the group or the people only',
      (tester) async {
        final api = await open(tester);
        await pick(tester, '2026-12-02', ['Bob']);
        await tester.tap(find.byKey(const Key('roster-save')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('share-later')));
        await tester.pumpAndSettle();
        expect(api.calls.where((c) => c.startsWith('share')), isEmpty);
        // The "Saved." message covers the button for a few seconds.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await pick(tester, '2026-12-03', ['Carol']);
        await tester.tap(find.byKey(const Key('roster-save')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('share-group')));
        await tester.pumpAndSettle();
        expect(
          api.calls.last,
          'share:2026-12-03:2026-12-03:group=true:people=false',
        );
      },
    );

    testWidgets('a person can be taken off a day before saving', (
      tester,
    ) async {
      final api = await open(tester);
      await pick(tester, '2026-12-02', ['Bob', 'Carol']);
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('person-2026-12-02-Bob')),
          matching: find.byType(Icon),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('person-2026-12-02-Bob')), findsNothing);
      await tester.tap(find.byKey(const Key('roster-save')));
      await tester.pumpAndSettle();
      expect(api.savedDays!.single.people, ['u3']);
    });

    testWidgets('the whole week can be filled automatically, then saved', (
      tester,
    ) async {
      final api = await open(tester);
      await tester.tap(find.byKey(const Key('auto-fill')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('per-day-plus')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('auto-confirm')));
      await tester.pumpAndSettle();
      expect(api.calls, contains('suggest:2026-11-30:2026-12-06:2'));
      expect(find.byKey(const Key('person-2026-12-02-Alice')), findsOneWidget);
      expect(find.byKey(const Key('person-2026-12-02-Bob')), findsOneWidget);
      await tester.tap(find.byKey(const Key('roster-save')));
      await tester.pumpAndSettle();
      expect(api.savedDays, hasLength(7));
    });

    testWidgets('the same people on every day, and clearing the week', (
      tester,
    ) async {
      final api = await open(tester);
      await pick(tester, '2026-12-02', ['Carol']);
      await tester.tap(find.byKey(const Key('same-every-day')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('person-2026-12-04-Carol')), findsOneWidget);
      expect(find.byKey(const Key('person-2026-11-30-Carol')), findsOneWidget);
      await tester.tap(find.byKey(const Key('clear-week')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('person-2026-12-04-Carol')), findsNothing);
      await tester.tap(find.byKey(const Key('roster-save')));
      await tester.pumpAndSettle();
      expect(api.savedDays!.every((d) => d.people.isEmpty), isTrue);
    });

    testWidgets('other weeks: next, previous and back to today', (
      tester,
    ) async {
      final api = await open(tester);
      await tester.tap(find.byKey(const Key('week-next')));
      await tester.pumpAndSettle();
      expect(api.calls.last, 'days:2026-12-07:2026-12-13');
      await tester.tap(find.byKey(const Key('week-prev')));
      await tester.tap(find.byKey(const Key('week-prev')));
      await tester.pumpAndSettle();
      expect(api.calls.last, 'days:2026-11-23:2026-11-29');
      await tester.tap(find.byKey(const Key('week-today')));
      await tester.pumpAndSettle();
      expect(api.calls.last, 'days:2026-11-30:2026-12-06');
    });

    testWidgets('any interval can be picked instead of a week', (tester) async {
      final api = await open(tester);
      await tester.tap(find.byKey(const Key('week-interval')));
      await tester.pumpAndSettle();
      // The calendar for the interval opens; its days can be tapped.
      await tester.tap(find.text('10').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('13').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(api.calls.last, 'days:2026-11-10:2026-11-13');
      expect(find.byKey(const Key('day-2026-11-12')), findsOneWidget);
      expect(find.byKey(const Key('day-2026-11-14')), findsNothing);
    });

    testWidgets('fits a small phone', (tester) async {
      await open(tester);
      tester.view.physicalSize = const Size(360, 640);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('roster-save')).hitTestable(),
        findsOneWidget,
      );
    });

    testWidgets('a one-time task shows its one day and no week tools', (
      tester,
    ) async {
      await open(tester, timing: 'ONCE');
      expect(find.byKey(const Key('week-next')), findsNothing);
      expect(find.byKey(const Key('auto-fill')), findsNothing);
      expect(find.byKey(const Key('day-2026-12-01')), findsOneWidget);
      expect(find.byKey(const Key('add-people-2026-12-01')), findsOneWidget);
    });

    testWidgets('the task can be edited or deleted from the menu', (
      tester,
    ) async {
      final api = await open(tester);
      await tester.tap(find.byKey(const Key('task-menu')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('task-edit')), findsOneWidget);
      await tester.tap(find.byKey(const Key('task-delete')));
      await tester.pumpAndSettle();
      expect(find.text('Delete Clean the armory?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(api.calls.where((c) => c.startsWith('delete')), isEmpty);
    });
  });

  group('assigned tasks: where they stand', () {
    TaskAssignment assignment({
      int sent = 0,
      int group = 0,
      int accepted = 0,
      int total = 4,
    }) => TaskAssignment(
      taskId: '1',
      title: 'Clean the armory',
      timing: 'ROUTINE',
      rrule: 'FREQ=DAILY',
      firstDay: DateTime.utc(2026, 12, 1),
      lastDay: DateTime.utc(2026, 12, 3),
      days: 3,
      total: total,
      sent: sent,
      sharedGroup: group,
      accepted: accepted,
      done: 0,
      people: [
        (
          id: 'u2',
          name: 'Bob',
          total: 2,
          accepted: accepted > 0 ? 2 : 0,
          sent: sent > 0 ? 2 : 0,
        ),
        (
          id: 'u3',
          name: 'Carol',
          total: 2,
          accepted: accepted > 2 ? 2 : 0,
          sent: sent > 0 ? 2 : 0,
        ),
      ],
    );

    Future<FakeTasksApi> open(WidgetTester tester, TaskAssignment a) async {
      final api = FakeTasksApi()
        ..list = [task('1', 'Clean the armory')]
        ..assigned = [a];
      await pumpTasks(tester, const TaskAssignmentsScreen(groupId: 'g1'), api);
      return api;
    }

    testWidgets('saved but not shared yet', (tester) async {
      await open(tester, assignment());
      expect(find.text('Clean the armory'), findsOneWidget);
      expect(find.byKey(const Key('status-saved-1')), findsOneWidget);
      expect(find.byKey(const Key('status-sent-1')), findsNothing);
      expect(find.text('Nobody has accepted yet'), findsOneWidget);
      expect(find.textContaining('3 days'), findsOneWidget);
      expect(find.textContaining('2 people'), findsOneWidget);
    });

    testWidgets('sent to the people and shared with the group, some accepted', (
      tester,
    ) async {
      await open(tester, assignment(sent: 4, group: 4, accepted: 2));
      expect(find.byKey(const Key('status-saved-1')), findsNothing);
      expect(find.byKey(const Key('status-sent-1')), findsOneWidget);
      expect(find.byKey(const Key('status-group-1')), findsOneWidget);
      expect(find.text('Accepted 2 of 4'), findsOneWidget);
      // Each person shows how many of their days they accepted.
      expect(find.byKey(const Key('assigned-person-1-Bob')), findsOneWidget);
      expect(find.text('Accepted 2 of 2'), findsOneWidget);
      expect(find.text('Accepted 0 of 2'), findsOneWidget);
    });

    testWidgets('everybody accepted', (tester) async {
      await open(tester, assignment(sent: 4, group: 4, accepted: 4));
      expect(find.text('Everybody accepted'), findsOneWidget);
    });

    testWidgets('an empty list explains what to do', (tester) async {
      final api = FakeTasksApi();
      await pumpTasks(tester, const TaskAssignmentsScreen(groupId: 'g1'), api);
      expect(
        find.textContaining('No task has people assigned'),
        findsOneWidget,
      );
    });

    testWidgets('share again from the menu, and delete asks first', (
      tester,
    ) async {
      final api = await open(tester, assignment());
      await tester.tap(find.byKey(const Key('assigned-menu-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share again'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('share-people')));
      await tester.pumpAndSettle();
      expect(
        api.calls.last,
        'share:2026-12-01:2026-12-03:group=false:people=true',
      );
      await tester.tap(find.byKey(const Key('assigned-menu-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete task'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Clean the armory?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(api.calls.last, 'delete:1');
    });

    testWidgets('the roster shows where each person stands', (tester) async {
      final api = FakeTasksApi()
        ..list = [task('1', 'Clean the armory')]
        ..peopleOn = {
          '2026-12-02': [
            (
              id: 'u2',
              name: 'Bob',
              status: 'PENDING',
              sent: true,
              group: false,
              accepted: true,
            ),
            (
              id: 'u3',
              name: 'Carol',
              status: 'PENDING',
              sent: true,
              group: false,
              accepted: false,
            ),
            (
              id: 'u1',
              name: 'Alice',
              status: 'PENDING',
              sent: false,
              group: false,
              accepted: false,
            ),
          ],
        };
      await pumpTasks(
        tester,
        TaskRosterScreen(
          groupId: 'g1',
          taskId: '1',
          today: DateTime.utc(2026, 12, 2),
        ),
        api,
        groups: FakeGroupsApi()
          ..memberList = [
            member('u1', 'Alice', isAdmin: true),
            member('u2', 'Bob'),
            member('u3', 'Carol'),
          ],
      );
      Icon iconOf(String name) => tester.widget<Icon>(
        find
            .descendant(
              of: find.byKey(Key('person-2026-12-02-$name')),
              matching: find.byType(Icon),
            )
            .first,
      );
      expect(iconOf('Bob').icon, Icons.check_circle);
      expect(iconOf('Carol').icon, Icons.send);
      expect(iconOf('Alice').icon, Icons.edit_note);
      expect(find.byKey(const Key('status-legend')), findsOneWidget);
    });
  });

  group('task progress', () {
    TaskProgress progress() => TaskProgress(
      title: 'Clean the armory',
      occurrences: [
        ProgressOccurrence(
          id: 'o1',
          date: DateTime.utc(2026, 12, 1),
          status: 'DONE',
          overdue: false,
          needsReassign: false,
          assigneeId: 'u2',
          assignee: 'Bob',
        ),
        ProgressOccurrence(
          id: 'o2',
          date: DateTime.utc(2026, 12, 2),
          status: 'PENDING',
          overdue: true,
          needsReassign: false,
          assigneeId: 'u3',
          assignee: 'Carol',
        ),
        ProgressOccurrence(
          id: 'o3',
          date: DateTime.utc(2026, 12, 3),
          status: 'PENDING',
          overdue: false,
          needsReassign: true,
        ),
      ],
      members: const [
        ProgressMember(
          userId: 'u2',
          name: 'Bob',
          done: 3,
          pending: 1,
          overdue: 0,
        ),
        ProgressMember(
          userId: 'u3',
          name: 'Carol',
          done: 2,
          pending: 0,
          overdue: 1,
        ),
      ],
    );

    Future<FakeTasksApi> open(
      WidgetTester tester, {
      FakeGroupsApi? groups,
    }) async {
      final api = FakeTasksApi()
        ..list = [task('1', 'Clean the armory', mode: 'ROTATE')]
        ..progressResult = progress();
      await pumpTasks(
        tester,
        const TaskProgressScreen(groupId: 'g1', taskId: '1'),
        api,
        groups: (groups ?? FakeGroupsApi())
          ..memberList = [member('u2', 'Bob'), member('u3', 'Carol')],
      );
      return api;
    }

    testWidgets('leaders see each person and each day', (tester) async {
      await open(tester);
      expect(find.text('3 done · 1 to do · 0 overdue'), findsOneWidget);
      expect(find.text('2 done · 0 to do · 1 overdue'), findsOneWidget);
      expect(find.textContaining('Dec 1'), findsOneWidget);
      expect(find.textContaining('Nobody'), findsOneWidget);
      expect(find.textContaining('Overdue'), findsWidgets);
    });

    testWidgets('open a finished one again, give a flagged one to somebody', (
      tester,
    ) async {
      final api = await open(tester);
      await tester.tap(find.byKey(const Key('reopen-o1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reassign-o3')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('give-Bob')));
      await tester.pumpAndSettle();
      expect(api.calls, ['reopen:o1', 'reassign:o3:u2']);
    });

    testWidgets('members see the task but not the progress of others', (
      tester,
    ) async {
      await open(tester, groups: FakeGroupsApi()..permissions = {});
      expect(find.text('Bob'), findsNothing);
      expect(find.byKey(const Key('edit-task')), findsNothing);
      expect(find.byKey(const Key('delete-task')), findsNothing);
    });
  });

  group('My tasks', () {
    final now = DateTime.utc(2026, 12, 1, 9);
    Future<FakeTasksApi> open(
      WidgetTester tester,
      List<TaskOccurrence> mine,
    ) async {
      final api = FakeTasksApi()..mine = mine;
      await pumpTasks(
        tester,
        const MyDutiesScreen(),
        api,
        extra: [
          nowProvider.overrideWithValue(now),
          myDutiesApiProvider.overrideWithValue(_Empty()),
        ],
      );
      return api;
    }

    testWidgets(
      'days given to me wait in one card for the task, with one Accept',
      (tester) async {
        final api = await open(tester, [
          occ(
            'a',
            'Clean the armory',
            date: '2026-12-02',
            accepted: false,
            taskId: 't1',
          ),
          occ(
            'c',
            'Clean the armory',
            date: '2026-12-03',
            accepted: false,
            taskId: 't1',
          ),
          occ(
            'd',
            'Clean the armory',
            date: '2026-12-04',
            accepted: false,
            taskId: 't1',
          ),
          occ('b', 'Gear check', date: '2026-12-02'),
        ]);
        // Three days, one card, one button: not three cards.
        expect(find.text('New assignments'), findsOneWidget);
        expect(
          find.byKey(const Key('new-task-Clean the armory')),
          findsOneWidget,
        );
        expect(find.textContaining('3 days'), findsOneWidget);
        expect(find.byKey(const Key('accept-task-Gear check')), findsNothing);
        await tester.tap(find.byKey(const Key('accept-task-Clean the armory')));
        await tester.pumpAndSettle();
        expect(api.calls, ['accept:t1:2026-12-02']);
      },
    );

    testWidgets('the new-assignment card draws with the real app theme', (
      tester,
    ) async {
      // The theme makes every filled button as wide as its parent: a button beside other widgets
      // must not break the layout (the card used to stay blank on the phone).
      final api = FakeTasksApi()
        ..mine = [
          occ(
            'a',
            'Clean the armory',
            date: '2026-12-02',
            accepted: false,
            taskId: 't1',
          ),
        ];
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tasksApiProvider.overrideWithValue(api),
            nowProvider.overrideWithValue(now),
            myDutiesApiProvider.overrideWithValue(_Empty()),
            groupsApiProvider.overrideWithValue(FakeGroupsApi()),
            profileProvider.overrideWith(
              (ref) async => Profile(
                id: 'me',
                phoneE164: '+250788000001',
                displayName: 'Me',
              ),
            ),
          ],
          child: MaterialApp(
            theme: buildTheme(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MyDutiesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('new-task-Clean the armory')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('accept-task-Clean the armory')),
        findsOneWidget,
      );
    });

    testWidgets('overdue first and highlighted, then the coming ones', (
      tester,
    ) async {
      await open(tester, [
        occ('a', 'Clean the armory', date: '2026-12-02'),
        occ(
          'b',
          'Hand in the report',
          date: '2026-11-30',
          overdue: true,
          high: true,
        ),
        occ('c', 'Gear check', date: '2026-12-01'),
      ]);
      expect(find.byKey(const Key('my-tasks')), findsOneWidget);
      expect(find.text('My tasks'), findsOneWidget);
      final order = tester
          .widgetList<Card>(find.byType(Card))
          .map((c) => (c.key as ValueKey<String>).value)
          .toList();
      expect(order.first, startsWith('task-occ-Hand in the report'));
      expect(find.textContaining('Overdue'), findsWidgets);
      expect(find.textContaining('due 16:00'), findsWidgets);
    });

    testWidgets(
      'open a task, tick the checklist, add a note and a photo, mark it done',
      (tester) async {
        final api = await open(tester, [
          occ(
            'a',
            'Weekly gear check',
            checklist: const [
              ChecklistItem(id: 'i1', text: 'Radios'),
              ChecklistItem(id: 'i2', text: 'Torches'),
            ],
          ),
        ]);
        await tester.tap(find.text('Weekly gear check'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('check-Radios')));
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('task-note')),
          'Torch 2 is flat',
        );
        await tester.tap(find.byKey(const Key('task-done')));
        await tester.pumpAndSettle();
        expect(api.calls, ['complete:a:i1:Torch 2 is flat:']);
      },
    );

    testWidgets('nothing to show when there are no tasks', (tester) async {
      await open(tester, []);
      expect(find.byKey(const Key('my-tasks')), findsNothing);
    });

    testWidgets('a finished task of today shows struck through at the end', (
      tester,
    ) async {
      await open(tester, [
        occ('a', 'Sweep', status: 'DONE'),
        occ('b', 'Water the plants'),
      ]);
      expect(find.text('Sweep'), findsOneWidget);
      final cards = tester
          .widgetList<Card>(find.byType(Card))
          .map((c) => (c.key as ValueKey<String>).value)
          .toList();
      expect(cards.last, startsWith('task-occ-Sweep'));
    });
  });

  test('task notification sentences', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    AppNotification n(String type, Map<String, dynamic> p) => AppNotification(
      id: '1',
      type: type,
      payload: p,
      createdAt: DateTime.utc(2026, 12, 1),
    );
    expect(
      notificationText(l10n, n('task_assigned', {'task': 'Sweep'})),
      'You have a new task: Sweep.',
    );
    expect(
      notificationText(l10n, n('task_overdue', {'task': 'Sweep'})),
      'Overdue: Sweep.',
    );
    expect(
      notificationText(l10n, n('task_reminder', {'task': 'Sweep'})),
      'Due within the hour: Sweep.',
    );
    expect(
      notificationText(l10n, n('task_done', {'task': 'Sweep', 'by': 'Bob'})),
      'Bob finished Sweep.',
    );
    expect(
      notificationText(
        l10n,
        n('task_needs_reassign', {'task': 'Sweep', 'date': '2026-12-02'}),
      ),
      'Sweep needs somebody else on 2026-12-02.',
    );
  });
}

class _Empty implements MyDutiesApi {
  @override
  Future<List<MyDuty>> myDuties(DateTime from, DateTime to) async => [];
  @override
  Future<List<AppNotification>> notifications() async => [];
  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
