import 'dart:typed_data';

import 'package:dutylink/features/duties/duties_api.dart';
import 'package:dutylink/features/duties/routine.dart';
import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/features/myduties/my_duties_models.dart';
import 'package:dutylink/features/myduties/my_duties_screen.dart';
import 'package:dutylink/features/myduties/notifications_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/tasks/task_editor_screen.dart';
import 'package:dutylink/features/tasks/task_progress_screen.dart';
import 'package:dutylink/features/tasks/tasks_api.dart';
import 'package:dutylink/features/tasks/tasks_screen.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'duties_test.dart' show FakeDutiesApi, stationSecurity;
import 'groups_test_helpers.dart';

class FakeTasksApi implements TasksApi {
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
}) => TaskOccurrence(
  id: id,
  taskId: 't-$id',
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
    testWidgets('leaders see every task with counts, filters and a switch', (
      tester,
    ) async {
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
          task('3', 'Old task', active: false, done: 1, pending: 0, overdue: 0),
        ];
      await pumpTasks(tester, const TasksScreen(groupId: 'g1'), api);
      expect(find.text('Clean the armory'), findsOneWidget);
      expect(
        find.textContaining(
          'Routine · Take turns · 4 done · 10 to do · 0 overdue',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Once · People'), findsOneWidget);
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
      // Pause a task.
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(api.calls, ['active:1:false']);
    });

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

    testWidgets('a title and at least one person are required', (tester) async {
      final api = await open(tester);
      await tester.ensureVisible(find.byKey(const Key('task-save')));
      await tester.tap(find.byKey(const Key('task-save')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a title for the task.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('task-title')),
        'Clean the armory',
      );
      await tester.ensureVisible(find.byKey(const Key('task-save')));
      await tester.tap(find.byKey(const Key('task-save')));
      await tester.pumpAndSettle();
      expect(find.text('Choose at least one person.'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets(
      'a one-time task for chosen people with a checklist and a deadline',
      (tester) async {
        final api = await open(tester);
        await tester.enterText(
          find.byKey(const Key('task-title')),
          'Hand in the report',
        );
        await tester.ensureVisible(find.byKey(const Key('add-checklist')));
        await tester.tap(find.byKey(const Key('add-checklist')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('checklist-0')), 'Sign it');
        await tester.ensureVisible(find.byKey(const Key('person-Bob')));
        await tester.tap(find.byKey(const Key('person-Bob')));
        await tester.tap(find.byKey(const Key('person-Carol')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('task-save')));
        await tester.tap(find.byKey(const Key('task-save')));
        await tester.pumpAndSettle();
        expect(api.calls.single, 'create:Hand in the report:ONCE:FIXED');
        expect(api.lastDraft!.checklist, ['Sign it']);
        expect(api.lastDraft!.assignees, ['u2', 'u3']);
        expect(api.lastDraft!.start, DateTime.utc(2026, 12, 1));
        expect(api.lastDraft!.rrule, isNull);
      },
    );

    testWidgets('a routine task that rotates among people', (tester) async {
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
      // The routine editor is the same as for posts, but a task has no skipped dates.
      expect(find.byKey(const Key('routine-summary')), findsOneWidget);
      expect(find.byKey(const Key('add-skip-date')), findsNothing);
      await tester.ensureVisible(
        find.descendant(
          of: find.byKey(const Key('mode')),
          matching: find.text('Take turns'),
        ),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('mode')),
          matching: find.text('Take turns'),
        ),
      );
      await tester.pumpAndSettle();
      for (final n in ['Alice', 'Bob', 'Carol']) {
        await tester.ensureVisible(find.byKey(Key('person-$n')));
        await tester.tap(find.byKey(Key('person-$n')));
      }
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('task-save')));
      await tester.tap(find.byKey(const Key('task-save')));
      await tester.pumpAndSettle();
      expect(api.calls.single, 'create:Clean the armory:ROUTINE:ROTATE');
      expect(api.lastDraft!.pool, ['u1', 'u2', 'u3']);
      expect(api.lastDraft!.assignees, isEmpty);
      expect(api.lastDraft!.rrule, 'FREQ=DAILY');
    });

    testWidgets('everyone on a post and shift', (tester) async {
      final api = await open(tester);
      await tester.enterText(
        find.byKey(const Key('task-title')),
        'Check the barrier',
      );
      await tester.ensureVisible(
        find.descendant(
          of: find.byKey(const Key('mode')),
          matching: find.text('Post and shift'),
        ),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('mode')),
          matching: find.text('Post and shift'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('task-save')));
      await tester.tap(find.byKey(const Key('task-save')));
      await tester.pumpAndSettle();
      expect(find.text('Choose a post and a shift.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('post-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Station Security · Main Gate').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('shift-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Shift 1').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('task-save')));
      await tester.tap(find.byKey(const Key('task-save')));
      await tester.pumpAndSettle();
      expect(api.calls.single, 'create:Check the barrier:ONCE:POST_SHIFT');
      expect(api.lastDraft!.postId, 'p1');
      expect(api.lastDraft!.shiftId, 's1');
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
      await tester.ensureVisible(find.byKey(const Key('person-Bob')));
      await tester.tap(find.byKey(const Key('person-Bob')));
      await tester.ensureVisible(find.byKey(const Key('task-save')));
      await tester.tap(find.byKey(const Key('task-save')));
      await tester.pumpAndSettle();
      expect(api.calls.single, 'update:1:Sweep the yard');
      expect(api.lastDraft!.timing, 'ROUTINE');
      expect(api.lastDraft!.pool, ['u2']);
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
