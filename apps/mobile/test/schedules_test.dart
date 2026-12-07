import 'package:dutylink/features/duties/duties_api.dart';
import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/features/myduties/my_duties_models.dart';
import 'package:dutylink/features/groups/groups_models.dart';
import 'package:dutylink/features/schedules/post_assign_screens.dart';
import 'package:dutylink/features/schedules/board_controller.dart';
import 'package:dutylink/features/schedules/new_schedule_screen.dart';
import 'package:dutylink/features/schedules/schedule_board_screen.dart';
import 'package:dutylink/features/schedules/schedules_api.dart';
import 'package:dutylink/features/schedules/schedules_list_screen.dart';
import 'package:dutylink/features/schedules/schedules_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'duties_test.dart' show FakeDutiesApi, stationSecurity;
import 'groups_test_helpers.dart';
import 'schedules_test_helpers.dart';

BoardSlot slot(
  String id,
  String shift,
  String start,
  String end,
  String date, {
  String post = 'Main Gate',
  int unit = 1,
  String? user,
  bool locked = false,
  bool needsReplacement = false,
  String? source,
  List<Map<String, dynamic>> warnings = const [],
  String duty = 'Station Security',
}) {
  final day = int.parse(date.substring(8));
  return BoardSlot(
    id: id,
    dutyName: duty,
    dutyColor: '#1B3168',
    postName: post,
    shiftName: shift,
    date: DateTime.utc(2026, 12, day),
    unit: unit,
    startsAt: DateTime.utc(2026, 12, day, int.parse(start.substring(0, 2))),
    endsAt: DateTime.utc(2026, 12, day, int.parse(end.substring(0, 2))),
    startLocal: start,
    endLocal: end,
    locked: locked,
    needsReplacement: needsReplacement,
    userId: user,
    userName: user == null ? null : 'User $user',
    source: source ?? (user == null ? null : 'MANUAL'),
    warnings: warnings,
  );
}

ScheduleBoard sampleBoard({
  String? lockedBy,
  bool lockedByMe = false,
  String status = 'DRAFT',
  List<BoardSlot>? slots,
}) => ScheduleBoard(
  id: 's1',
  groupId: 'g1',
  name: 'Week 1 Dec',
  status: status,
  periodType: 'WEEKLY',
  startDate: DateTime.utc(2026, 12, 1),
  endDate: DateTime.utc(2026, 12, 2),
  revision: 0,
  timezone: 'Africa/Kigali',
  lockedByName: lockedBy,
  lockedByMe: lockedByMe,
  slots:
      slots ??
      [
        slot('a1', 'Shift 1', '06:00', '14:00', '2026-12-01', unit: 1),
        slot(
          'a2',
          'Shift 1',
          '06:00',
          '14:00',
          '2026-12-01',
          unit: 2,
          user: 'bob',
        ),
        slot('b1', 'Shift 2', '14:00', '22:00', '2026-12-01'),
        slot('c1', 'Shift 1', '06:00', '14:00', '2026-12-02'),
        slot('d1', 'Night', '22:00', '06:00', '2026-12-01', post: 'Patrol'),
      ],
);

Candidate cand(
  String id,
  String name,
  CandidateState s, [
  List<Map<String, dynamic>> problems = const [],
]) => Candidate(userId: id, displayName: name, state: s, problems: problems);

Future<void> pumpBoard(
  WidgetTester tester,
  FakeSchedulesApi api, {
  bool canEdit = true,
}) async {
  await pumpScreen(
    tester,
    ScheduleBoardScreen(scheduleId: 's1', canEdit: canEdit),
    api: FakeGroupsApi(),
    overrides: [schedulesApiProvider.overrideWithValue(api)],
  );
}

Map<String, dynamic> assign(String slot, String user) => {
  'op': 'assign',
  'slot': slot,
  'user': user,
};

void main() {
  setUpAll(() => boardGridDefault = true);
  group('board', () {
    testWidgets('shows posts, shifts, days, people and progress', (
      tester,
    ) async {
      final api = FakeSchedulesApi(sampleBoard());
      await pumpBoard(tester, api);
      expect(find.text('Week 1 Dec'), findsOneWidget);
      expect(find.text('Main Gate'), findsNWidgets(2)); // two shift rows
      expect(find.text('Patrol'), findsOneWidget);
      expect(find.text('06:00–14:00'), findsOneWidget);
      expect(find.text('22:00–06:00'), findsOneWidget);
      expect(find.textContaining('Tue 1 Dec'), findsOneWidget);
      expect(find.textContaining('Wed 2 Dec'), findsOneWidget);
      expect(find.text('User bob'), findsOneWidget);
      expect(find.text('Open'), findsNWidgets(4));
      expect(
        (tester.widget(find.byKey(const Key('board-progress'))) as Text).data,
        '1 of 5 filled',
      );
      // The draft is taken for editing.
      expect(api.calls, contains('lock'));
    });

    testWidgets(
      'a shift of a day is filled in one go: tick people in, untick them out',
      (tester) async {
        final api = FakeSchedulesApi(sampleBoard())
          ..candidateList = [
            cand('bob', 'Bob', CandidateState.assignedHere),
            cand('dave', 'Dave', CandidateState.available),
          ];
        await pumpBoard(tester, api);
        // Main Gate, Shift 1 on 1 Dec needs two people; Bob is one of them.
        await tester.tap(find.byKey(const Key('slot-a1')));
        await tester.pumpAndSettle();
        Text count() => tester.widget<Text>(
          find.descendant(
            of: find.byKey(const Key('cell-count')),
            matching: find.byType(Text),
          ),
        );
        expect(count().data, '1 of 2');
        expect(find.text('In this shift (1)'), findsOneWidget);
        await tester.tap(find.byKey(const Key('candidate-Dave')));
        await tester.pumpAndSettle();
        expect(api.applied.last.single, assign('a1', 'dave'));
        expect(count().data, '2 of 2');
        // The sheet stays open: unticking Bob frees his place.
        await tester.tap(find.byKey(const Key('candidate-Bob')));
        await tester.pumpAndSettle();
        expect(api.applied.last.single, {'op': 'remove', 'slot': 'a2'});
        expect(count().data, '1 of 2');
        await tester.tap(find.byKey(const Key('cell-done')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('cell-count')), findsNothing);
        expect(find.text('User dave'), findsOneWidget);
      },
    );

    testWidgets('tap an open slot, pick an available member', (tester) async {
      final api = FakeSchedulesApi(sampleBoard())
        ..candidateList = [
          cand('dave', 'Dave', CandidateState.available),
          cand('carol', 'Carol', CandidateState.assignedElsewhere, [
            {
              'code': 'OVERLAP',
              'group_name': 'Night Patrol',
              'when': 'Tue 01 Dec 06:00-10:00',
            },
          ]),
          cand('erin', 'Erin', CandidateState.unavailable, [
            {'code': 'UNAVAILABLE', 'kind': 'SICK', 'until': '03 Dec'},
          ]),
        ];
      await pumpBoard(tester, api);
      await tester.tap(find.byKey(const Key('slot-a1')));
      await tester.pumpAndSettle();
      // Free people come first; the others are one tap lower, with the reason shown.
      expect(find.text('Available (1)'), findsOneWidget);
      expect(find.text('Already assigned (1)'), findsNothing);
      await tester.tap(find.byKey(const Key('more-candidates')));
      await tester.pumpAndSettle();
      expect(find.text('Already assigned (1)'), findsOneWidget);
      expect(find.text('Unavailable (1)'), findsOneWidget);
      expect(
        find.textContaining('Busy in Night Patrol (Tue 01 Dec 06:00-10:00)'),
        findsOneWidget,
      );
      expect(find.textContaining('Sick until 03 Dec'), findsOneWidget);
      await tester.tap(find.byKey(const Key('candidate-Dave')));
      await tester.pumpAndSettle();
      expect(api.applied.single.single, assign('a1', 'dave'));
      expect(find.text('User dave'), findsOneWidget);
      expect(
        (tester.widget(find.byKey(const Key('board-progress'))) as Text).data,
        '2 of 5 filled',
      );
    });

    testWidgets('over-assigning shows the warnings and needs a reason', (
      tester,
    ) async {
      final api = FakeSchedulesApi(sampleBoard())
        ..candidateList = [
          cand('carol', 'Carol', CandidateState.assignedElsewhere),
        ]
        ..problemsOnce = [
          {
            'slot': 'a1',
            'user': 'carol',
            'problems': [
              {
                'code': 'OVERLAP',
                'post_name': 'Patrol',
                'shift_name': 'Night',
                'when': 'Tue 01 Dec 22:00-06:00',
              },
              {'code': 'MAX_PER_DAY', 'count': 2, 'max': 1},
            ],
          },
        ];
      await pumpBoard(tester, api);
      await tester.tap(find.byKey(const Key('slot-a1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('more-candidates')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('candidate-Carol')));
      await tester.pumpAndSettle();
      expect(find.text('Check before assigning'), findsOneWidget);
      expect(find.textContaining('Already on Patrol, Night'), findsOneWidget);
      expect(
        find.textContaining('2 shifts that day (limit 1)'),
        findsOneWidget,
      );
      // Nothing is applied until the scheduler chooses to ignore the warning.
      expect(api.applied, isEmpty);
      await tester.enterText(
        find.byKey(const Key('override-reason')),
        'Short of people',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('override-confirm')));
      await tester.pumpAndSettle();
      expect(api.applied.single.single['op'], 'assign');
      expect(api.reasons.single, 'Short of people');
      expect(find.text('User carol'), findsOneWidget);
    });

    testWidgets('cancelling the warning changes nothing', (tester) async {
      final api = FakeSchedulesApi(sampleBoard())
        ..candidateList = [cand('carol', 'Carol', CandidateState.restViolation)]
        ..problemsOnce = [
          {
            'slot': 'a1',
            'user': 'carol',
            'problems': [
              {'code': 'REST', 'hours': 8, 'when': 'x'},
            ],
          },
        ];
      await pumpBoard(tester, api);
      await tester.tap(find.byKey(const Key('slot-a1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('more-candidates')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('candidate-Carol')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Less than 8 h rest'), findsOneWidget);
      await tester.tap(find.text('Do not assign'));
      await tester.pumpAndSettle();
      expect(api.applied, isEmpty);
      expect(find.text('User carol'), findsNothing);
    });

    testWidgets('long-press: remove, lock and unlock', (tester) async {
      final api = FakeSchedulesApi(sampleBoard());
      await pumpBoard(tester, api);
      await tester.longPress(find.byKey(const Key('slot-a2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu-lock')));
      await tester.pumpAndSettle();
      expect(api.applied.last.single, {'op': 'lock', 'slot': 'a2'});
      expect(find.byIcon(Icons.lock), findsOneWidget);
      // A locked person cannot be removed from the menu.
      await tester.longPress(find.byKey(const Key('slot-a2')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ListTile>(find.byKey(const Key('menu-remove'))).enabled,
        isFalse,
      );
      await tester.tap(find.byKey(const Key('menu-lock'))); // now "Unlock slot"
      await tester.pumpAndSettle();
      expect(api.applied.last.single, {'op': 'unlock', 'slot': 'a2'});
      await tester.longPress(find.byKey(const Key('slot-a2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu-remove')));
      await tester.pumpAndSettle();
      expect(api.applied.last.single, {'op': 'remove', 'slot': 'a2'});
      expect(find.text('User bob'), findsNothing);
    });

    testWidgets('swap two slots', (tester) async {
      final api = FakeSchedulesApi(sampleBoard());
      await pumpBoard(tester, api);
      await tester.longPress(find.byKey(const Key('slot-a2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('menu-swap')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('swap-banner')), findsOneWidget);
      await tester.tap(find.byKey(const Key('slot-b1')));
      await tester.pumpAndSettle();
      expect(api.applied.last.single, {'op': 'swap', 'a': 'a2', 'b': 'b1'});
      expect(find.byKey(const Key('swap-banner')), findsNothing);
    });

    testWidgets('colour is backed by icons: warning, replacement, auto', (
      tester,
    ) async {
      final api = FakeSchedulesApi(
        sampleBoard(
          slots: [
            slot(
              'w1',
              'Shift 1',
              '06:00',
              '14:00',
              '2026-12-01',
              user: 'x',
              warnings: [
                {'code': 'REST'},
              ],
            ),
            slot(
              'r1',
              'Shift 2',
              '14:00',
              '22:00',
              '2026-12-01',
              user: 'y',
              needsReplacement: true,
            ),
            slot(
              'p1',
              'Night',
              '22:00',
              '06:00',
              '2026-12-01',
              post: 'Patrol',
              user: 'z',
              source: 'AUTO',
            ),
          ],
        ),
      );
      await pumpBoard(tester, api);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      // One in the app bar (the Auto-fill button), one on the generated assignment.
      expect(find.byIcon(Icons.auto_awesome), findsNWidgets(2));
    });
  });

  group('undo and redo', () {
    testWidgets('undo and redo buttons replay the inverse batches', (
      tester,
    ) async {
      final api = FakeSchedulesApi(sampleBoard())
        ..candidateList = [cand('dave', 'Dave', CandidateState.available)];
      await pumpBoard(tester, api);
      expect(
        tester.widget<IconButton>(find.byKey(const Key('undo'))).onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const Key('slot-a1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('candidate-Dave')));
      await tester.pumpAndSettle();
      expect(find.text('User dave'), findsOneWidget);
      await tester.tap(find.byKey(const Key('cell-done')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('undo')));
      await tester.pumpAndSettle();
      expect(find.text('User dave'), findsNothing);
      expect(
        tester.widget<IconButton>(find.byKey(const Key('undo'))).onPressed,
        isNull,
      );
      expect(
        tester.widget<IconButton>(find.byKey(const Key('redo'))).onPressed,
        isNotNull,
      );
      await tester.tap(find.byKey(const Key('redo')));
      await tester.pumpAndSettle();
      expect(find.text('User dave'), findsOneWidget);
    });

    test('a new edit clears the redo stack', () async {
      final api = FakeSchedulesApi(sampleBoard());
      final c = BoardController(api, 's1');
      await c.load();
      await c.run([assign('a1', 'dave')]);
      await c.undo();
      expect(c.state.canRedo, isTrue);
      await c.run([assign('b1', 'erin')]);
      expect(c.state.canRedo, isFalse);
      expect(c.state.undoCount, 1);
    });

    test('50 steps back and forth', () async {
      final slots = [
        for (var i = 0; i < 60; i++)
          slot('x$i', 'Shift 1', '06:00', '14:00', '2026-12-01', unit: i + 1),
      ];
      final api = FakeSchedulesApi(sampleBoard(slots: slots));
      final c = BoardController(api, 's1');
      await c.load();
      for (var i = 0; i < 50; i++) {
        await c.run([assign('x$i', 'u$i')]);
      }
      expect(c.state.board!.filled, 50);
      expect(c.state.undoCount, 50);
      for (var i = 0; i < 50; i++) {
        expect(await c.undo(), isTrue);
      }
      expect(c.state.board!.filled, 0);
      expect(c.state.canUndo, isFalse);
      expect(c.state.redoCount, 50);
      for (var i = 0; i < 50; i++) {
        expect(await c.redo(), isTrue);
      }
      expect(c.state.board!.filled, 50);
      expect(await c.redo(), isFalse);
    });

    test('keeps at most $maxUndoSteps steps', () async {
      final slots = [
        for (var i = 0; i < 120; i++)
          slot('x$i', 'Shift 1', '06:00', '14:00', '2026-12-01', unit: i + 1),
      ];
      final c = BoardController(
        FakeSchedulesApi(sampleBoard(slots: slots)),
        's1',
      );
      await c.load();
      for (var i = 0; i < 110; i++) {
        await c.run([assign('x$i', 'u')]);
      }
      expect(c.state.undoCount, maxUndoSteps);
    });

    test('an edit that needs a reason is not recorded until applied', () async {
      final api = FakeSchedulesApi(sampleBoard())
        ..problemsOnce = [
          {'slot': 'a1', 'user': 'dave', 'problems': <Map<String, dynamic>>[]},
        ];
      final c = BoardController(api, 's1');
      await c.load();
      final first = await c.run([assign('a1', 'dave')]);
      expect(first.applied, isFalse);
      expect(c.state.undoCount, 0);
      final second = await c.run([assign('a1', 'dave')], reason: 'ok');
      expect(second.applied, isTrue);
      expect(c.state.undoCount, 1);
    });
  });

  group('auto-fill', () {
    testWidgets(
      'fills the open slots, shows the result and one undo reverts it',
      (tester) async {
        final api = FakeSchedulesApi(sampleBoard());
        await pumpBoard(tester, api);
        await tester.tap(find.byKey(const Key('auto-fill')));
        await tester.pumpAndSettle();
        expect(find.text('Auto-fill'), findsWidgets);
        await tester.tap(find.byKey(const Key('auto-fill-run')));
        await tester.pumpAndSettle();
        expect(api.lastOnlyEmpty, isTrue);
        expect(find.text('Auto-fill finished'), findsOneWidget);
        expect(
          (tester.widget(find.byKey(const Key('auto-fill-result'))) as Text)
              .data,
          'Filled 4 of 4 slots.',
        );
        expect(
          find.text('One tap on Undo takes the whole auto-fill back.'),
          findsOneWidget,
        );
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.text('Open'), findsNothing);
        // One undo takes all of it back, the manual person stays.
        await tester.tap(find.byKey(const Key('undo')));
        await tester.pumpAndSettle();
        expect(find.text('Open'), findsNWidgets(4));
        expect(find.text('User bob'), findsOneWidget);
      },
    );

    testWidgets('options: redo earlier auto-fill and only some days', (
      tester,
    ) async {
      final api = FakeSchedulesApi(sampleBoard());
      await pumpBoard(tester, api);
      await tester.tap(find.byKey(const Key('auto-fill')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('auto-redo')));
      await tester.tap(find.byKey(const Key('auto-day-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('auto-fill-run')));
      await tester.pumpAndSettle();
      expect(api.lastOnlyEmpty, isFalse);
      expect(api.lastDates, [DateTime.utc(2026, 12, 2)]);
      expect(find.text('Filled 1 of 1 slots.'), findsOneWidget);
    });

    testWidgets('slots that could not be filled are listed with the reason', (
      tester,
    ) async {
      final api = FakeSchedulesApi(sampleBoard())
        ..autoFillResult = const AutoFillResult(
          filled: 3,
          kept: 1,
          considered: 4,
          unfilled: [UnfilledSlot(slotId: 'd1', reason: 'ALL_UNAVAILABLE')],
        );
      await pumpBoard(tester, api);
      await tester.tap(find.byKey(const Key('auto-fill')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('auto-fill-run')));
      await tester.pumpAndSettle();
      expect(find.text('1 slot could not be filled:'), findsOneWidget);
      expect(
        find.textContaining(
          'Patrol · Night — everybody eligible is unavailable',
        ),
        findsOneWidget,
      );
      expect(find.text('1 manual or locked slots were kept.'), findsOneWidget);
    });

    testWidgets('only editors of a draft see the button', (tester) async {
      await pumpBoard(tester, FakeSchedulesApi(sampleBoard(status: 'SHARED')));
      expect(find.byKey(const Key('auto-fill')), findsNothing);
    });

    testWidgets('the auto icon marks generated assignments', (tester) async {
      final api = FakeSchedulesApi(
        sampleBoard(
          slots: [
            slot(
              'p1',
              'Night',
              '22:00',
              '06:00',
              '2026-12-01',
              post: 'Patrol',
              user: 'z',
              source: 'AUTO',
            ),
          ],
        ),
      );
      await pumpBoard(tester, api);
      expect(find.byIcon(Icons.auto_awesome), findsWidgets);
    });
  });

  group('drafts and editing rights', () {
    testWidgets('a second scheduler sees who is editing and cannot edit', (
      tester,
    ) async {
      final api = FakeSchedulesApi(sampleBoard(lockedBy: 'Alice'))
        ..lockError = const PostgrestException(
          message: 'being edited by Alice',
          code: 'P0001',
        );
      await pumpBoard(tester, api);
      expect(find.byKey(const Key('locked-banner')), findsOneWidget);
      expect(find.text('Read only: being edited by Alice'), findsOneWidget);
      expect(find.byKey(const Key('undo')), findsNothing);
      expect(find.byKey(const Key('save-draft')), findsNothing);
      await tester.tap(find.byKey(const Key('slot-a1')));
      await tester.pumpAndSettle();
      expect(api.calls.where((c) => c.startsWith('candidates')), isEmpty);
    });

    testWidgets('a shared schedule is read only', (tester) async {
      final api = FakeSchedulesApi(sampleBoard(status: 'SHARED'));
      await pumpBoard(tester, api);
      expect(find.byKey(const Key('save-draft')), findsNothing);
      expect(find.textContaining('Shared with the group'), findsOneWidget);
      // Read-only viewer instead of the editing grid.
      expect(find.byKey(const Key('slot-a1')), findsNothing);
      expect(find.text('By day'), findsOneWidget);
      expect(api.calls.where((c) => c.startsWith('candidates')), isEmpty);
    });

    testWidgets('people without SCHEDULE never try to take the lock', (
      tester,
    ) async {
      final api = FakeSchedulesApi(sampleBoard(status: 'SHARED'));
      await pumpBoard(tester, api, canEdit: false);
      expect(api.calls, isNot(contains('lock')));
    });

    testWidgets('Save draft lets go of the lock', (tester) async {
      final api = FakeSchedulesApi(sampleBoard());
      await pumpBoard(tester, api);
      await tester.tap(find.byKey(const Key('save-draft')));
      await tester.pumpAndSettle();
      expect(api.calls, contains('release'));
    });
  });

  group('schedules list and new schedule', () {
    testWidgets(
      'two schedules with the same name can be listed and one deleted',
      (tester) async {
        ScheduleSummary draft(String id, [String name = 'Week of Nov 25']) =>
            ScheduleSummary(
              id: id,
              name: name,
              status: 'DRAFT',
              periodType: 'WEEKLY',
              startDate: DateTime.utc(2026, 11, 25),
              endDate: DateTime.utc(2026, 12, 1),
              dutyNames: ['Station Security'],
              slotCount: 10,
              filledCount: 0,
            );
        final api = FakeSchedulesApi(sampleBoard())
          ..list = [draft('a'), draft('m', 'Other week'), draft('b')];
        await pumpScreen(
          tester,
          const SchedulesListScreen(groupId: 'g1'),
          api: FakeGroupsApi(),
          overrides: [schedulesApiProvider.overrideWithValue(api)],
        );
        expect(find.text('Week of Nov 25'), findsNWidgets(2));
        await tester.tap(find.byKey(const Key('schedule-menu-a')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete draft'));
        await tester.pumpAndSettle();
        // The confirmation names it; confirm.
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(api.calls.where((c) => c.startsWith('delete')), ['delete:a']);
      },
    );

    testWidgets('a draft has Edit and Delete in its menu; delete asks first', (
      tester,
    ) async {
      final api = FakeSchedulesApi(sampleBoard())
        ..list = [
          ScheduleSummary(
            id: 's1',
            name: 'Draft week',
            status: 'DRAFT',
            periodType: 'WEEKLY',
            startDate: DateTime.utc(2026, 12, 1),
            endDate: DateTime.utc(2026, 12, 7),
            dutyNames: ['Station Security'],
            slotCount: 60,
            filledCount: 12,
          ),
        ];
      await pumpScreen(
        tester,
        const SchedulesListScreen(groupId: 'g1'),
        api: FakeGroupsApi(),
        overrides: [schedulesApiProvider.overrideWithValue(api)],
      );
      await tester.tap(find.byKey(const Key('schedule-menu-s1')));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Archive'), findsOneWidget);
      await tester.tap(find.text('Delete draft'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(api.calls.where((c) => c.startsWith('delete')), isEmpty);
    });
    testWidgets('three tabs with progress', (tester) async {
      final api = FakeSchedulesApi(sampleBoard())
        ..list = [
          ScheduleSummary(
            id: 's1',
            name: 'Draft week',
            status: 'DRAFT',
            periodType: 'WEEKLY',
            startDate: DateTime.utc(2026, 12, 1),
            endDate: DateTime.utc(2026, 12, 7),
            dutyNames: ['Station Security'],
            slotCount: 60,
            filledCount: 12,
            lockedByName: 'Bob',
          ),
          ScheduleSummary(
            id: 's2',
            name: 'Old week',
            status: 'SHARED',
            periodType: 'WEEKLY',
            startDate: DateTime.utc(2026, 11, 24),
            endDate: DateTime.utc(2026, 11, 30),
            dutyNames: ['Station Security'],
            slotCount: 60,
            filledCount: 60,
          ),
        ];
      await pumpScreen(
        tester,
        const SchedulesListScreen(groupId: 'g1'),
        api: FakeGroupsApi(),
        overrides: [schedulesApiProvider.overrideWithValue(api)],
      );
      expect(find.text('Drafts'), findsOneWidget);
      expect(find.text('Draft week'), findsOneWidget);
      expect(find.textContaining('12 of 60 filled'), findsOneWidget);
      expect(find.textContaining('being edited by Bob'), findsOneWidget);
      expect(find.text('Old week'), findsNothing);
      await tester.tap(find.text('Shared'));
      await tester.pumpAndSettle();
      expect(find.text('Old week'), findsOneWidget);
      await tester.tap(find.text('Archived'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing here yet.'), findsOneWidget);
      expect(find.text('New schedule'), findsOneWidget);
    });

    testWidgets(
      'a group of a community can join a joint schedule with a code',
      (tester) async {
        final api = FakeSchedulesApi(sampleBoard());
        Future<void> open(List<GroupSummary> groups) => pumpScreen(
          tester,
          const SchedulesListScreen(groupId: 'g1'),
          api: FakeGroupsApi()..groups = groups,
          overrides: [schedulesApiProvider.overrideWithValue(api)],
        );
        await open([makeGroup()]);
        expect(find.byKey(const Key('join-with-code')), findsNothing);
        await open([
          GroupSummary(
            id: 'g1',
            name: 'Station A',
            timezone: 'Africa/Kigali',
            isAdmin: true,
            memberCount: 3,
            communityId: 'c1',
          ),
        ]);
        expect(find.byKey(const Key('join-with-code')), findsOneWidget);
      },
    );

    testWidgets('members without SCHEDULE cannot start one', (tester) async {
      final api = FakeSchedulesApi(sampleBoard());
      await pumpScreen(
        tester,
        const SchedulesListScreen(groupId: 'g1'),
        api: FakeGroupsApi()..permissions = {},
        overrides: [schedulesApiProvider.overrideWithValue(api)],
      );
      expect(find.text('New schedule'), findsNothing);
    });

    testWidgets('choose duties, weekly, start date, build the board', (
      tester,
    ) async {
      final api = FakeSchedulesApi(sampleBoard());
      final duties = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpScreen(
        tester,
        NewScheduleScreen(groupId: 'g1', today: DateTime.utc(2026, 12, 1)),
        api: FakeGroupsApi(),
        overrides: [
          schedulesApiProvider.overrideWithValue(api),
          dutiesApiProvider.overrideWithValue(duties),
        ],
      );
      // At least one duty is required.
      await tester.tap(find.byKey(const Key('create-schedule')));
      await tester.pumpAndSettle();
      expect(find.text('Choose at least one duty.'), findsOneWidget);
      expect(api.calls.where((c) => c.startsWith('create')), isEmpty);
      await tester.tap(find.byKey(const Key('pick-duty-Station Security')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('create-schedule')));
      await tester.pumpAndSettle();
      expect(api.calls.last, 'create:Week of Dec 1:d1:WEEKLY:2026-12-01');
    });

    testWidgets('a roster for two weeks or a month', (tester) async {
      final api = FakeSchedulesApi(sampleBoard());
      final duties = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpScreen(
        tester,
        NewScheduleScreen(groupId: 'g1', today: DateTime.utc(2026, 12, 1)),
        api: FakeGroupsApi(),
        overrides: [
          schedulesApiProvider.overrideWithValue(api),
          dutiesApiProvider.overrideWithValue(duties),
        ],
      );
      await tester.tap(find.byKey(const Key('pick-duty-Station Security')));
      await tester.pumpAndSettle();
      for (final p in ['DAILY', 'WEEKLY', 'TWO_WEEKS', 'MONTHLY']) {
        expect(find.byKey(Key('period-$p')), findsOneWidget);
      }
      await tester.tap(find.byKey(const Key('period-MONTHLY')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('create-schedule')));
      await tester.pumpAndSettle();
      expect(api.calls.last, 'create:Month from Dec 1:d1:MONTHLY:2026-12-01');
    });

    testWidgets(
      'without duties it explains what to do first, and offers to create one',
      (tester) async {
        await pumpScreen(
          tester,
          const NewScheduleScreen(groupId: 'g1'),
          api: FakeGroupsApi(),
          overrides: [
            schedulesApiProvider.overrideWithValue(
              FakeSchedulesApi(sampleBoard()),
            ),
            dutiesApiProvider.overrideWithValue(FakeDutiesApi()),
          ],
        );
        expect(
          find.textContaining('Create a duty with posts and shifts first'),
          findsOneWidget,
        );
        // The next step is a button, not only a sentence (a leader can create duties).
        expect(find.byKey(const Key('create-duty-first')), findsOneWidget);
      },
    );
  });

  group('post by post', () {
    setUp(() => boardGridDefault = false);
    tearDown(() => boardGridDefault = true);

    testWidgets('a draft opens on the list of posts with progress', (
      tester,
    ) async {
      final api = FakeSchedulesApi(sampleBoard());
      await pumpBoard(tester, api);
      expect(find.byKey(const Key('post-card-Main Gate')), findsOneWidget);
      expect(find.byKey(const Key('post-card-Patrol')), findsOneWidget);
      // Nothing is complete yet.
      expect(find.byIcon(Icons.check_circle), findsNothing);
    });

    testWidgets(
      'open a post, assign a member on a shift, finished post shows a check',
      (tester) async {
        final onlyPatrol = [
          slot('d1', 'Night', '22:00', '06:00', '2026-12-01', post: 'Patrol'),
        ];
        final api = FakeSchedulesApi(sampleBoard(slots: onlyPatrol))
          ..candidateList = [cand('carol', 'Carol', CandidateState.available)];
        await pumpBoard(tester, api);
        await tester.tap(find.byKey(const Key('post-card-Patrol')));
        await tester.pumpAndSettle();
        // The post shows only its shifts; a shift shows Person 1..n.
        expect(find.byKey(const Key('shift-card-Night')), findsOneWidget);
        expect(find.byKey(const Key('slot-d1')), findsNothing);
        await tester.tap(find.byKey(const Key('shift-card-Night')));
        await tester.pumpAndSettle();
        expect(find.text('Person 1'), findsOneWidget);
        expect(find.byKey(const Key('shift-complete')), findsNothing);
        await tester.tap(find.byKey(const Key('slot-d1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('candidate-Carol')));
        await tester.pumpAndSettle();
        expect(api.applied.single.single['op'], 'assign');
        expect(find.text('User carol'), findsOneWidget);
        expect(find.byKey(const Key('shift-complete')), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('post-complete')), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Completed · 1 of 1 filled'), findsOneWidget);
      },
    );

    testWidgets(
      'a shift opens on today and shows one day at a time; the day can be changed',
      (tester) async {
        final days = [
          slot('a', 'Shift 1', '06:00', '14:00', '2026-12-01'),
          slot('b', 'Shift 1', '06:00', '14:00', '2026-12-02'),
          slot('c', 'Shift 1', '06:00', '14:00', '2026-12-03'),
        ];
        final api = FakeSchedulesApi(sampleBoard(slots: days));
        await pumpBoard(tester, api);
        await tester.tap(find.byKey(const Key('post-card-Main Gate')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('shift-card-Shift 1')));
        await tester.pumpAndSettle();
        // Today is not part of this schedule: it opens on the first day.
        expect(
          tester.widget<Text>(find.byKey(const Key('scheduling-day'))).data,
          contains('December 1, 2026'),
        );
        expect(find.byKey(const Key('slot-a')), findsOneWidget);
        expect(find.byKey(const Key('slot-b')), findsNothing);
        await tester.tap(find.byKey(const Key('day-2026-12-02')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('slot-b')), findsOneWidget);
        expect(find.byKey(const Key('slot-a')), findsNothing);
      },
    );

    testWidgets('a shift opens on today when today is in the schedule', (
      tester,
    ) async {
      final days = [
        slot('a', 'Shift 1', '06:00', '14:00', '2026-12-01'),
        slot('b', 'Shift 1', '06:00', '14:00', '2026-12-02'),
      ];
      final api = FakeSchedulesApi(sampleBoard(slots: days));
      await pumpScreen(
        tester,
        ShiftSlotsScreen(
          scheduleId: 's1',
          canEdit: true,
          dutyName: 'Station Security',
          postName: 'Main Gate',
          shiftName: 'Shift 1',
          today: DateTime.utc(2026, 12, 2, 15),
        ),
        api: FakeGroupsApi(),
        overrides: [schedulesApiProvider.overrideWithValue(api)],
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('scheduling-day'))).data,
        allOf(contains('December 2, 2026'), contains('Today')),
      );
      expect(find.byKey(const Key('slot-b')), findsOneWidget);
      expect(find.byKey(const Key('slot-a')), findsNothing);
    });

    testWidgets('the same people can be placed on every day in one tap', (
      tester,
    ) async {
      final days = [
        slot('a', 'Shift 1', '06:00', '14:00', '2026-12-01', user: 'bob'),
        slot('b', 'Shift 1', '06:00', '14:00', '2026-12-02'),
        slot('c', 'Shift 1', '06:00', '14:00', '2026-12-03'),
      ];
      final api = FakeSchedulesApi(sampleBoard(slots: days));
      await pumpBoard(tester, api);
      await tester.tap(find.byKey(const Key('post-card-Main Gate')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('shift-card-Shift 1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('copy-to-all-days')));
      await tester.pumpAndSettle();
      expect(
        api.applied.single.map((o) => '${o['op']}:${o['slot']}:${o['user']}'),
        ['assign:b:bob', 'assign:c:bob'],
      );
    });

    testWidgets('a rule warning lets the scheduler obey or ignore it', (
      tester,
    ) async {
      final api =
          FakeSchedulesApi(
              sampleBoard(
                slots: [
                  slot(
                    'd1',
                    'Night',
                    '22:00',
                    '06:00',
                    '2026-12-01',
                    post: 'Patrol',
                  ),
                ],
              ),
            )
            ..candidateList = [
              cand('carol', 'Carol', CandidateState.assignedElsewhere),
            ]
            ..problemsOnce = [
              {
                'slot': 'd1',
                'user': 'carol',
                'problems': [
                  {
                    'code': 'OVERLAP',
                    'post_name': 'Main Gate',
                    'shift_name': 'Shift 1',
                    'when': 'Tue 01 Dec 06:00-14:00',
                  },
                ],
              },
            ];
      await pumpBoard(tester, api);
      await tester.tap(find.byKey(const Key('post-card-Patrol')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('shift-card-Night')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('slot-d1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('more-candidates')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('candidate-Carol')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Already on Main Gate'), findsOneWidget);
      // Obey: nothing is assigned.
      await tester.tap(find.text('Do not assign'));
      await tester.pumpAndSettle();
      expect(api.applied, isEmpty);
      // Ignore: assigned, with the default reason when none is typed.
      api.problemsOnce = [
        {
          'slot': 'd1',
          'user': 'carol',
          'problems': [
            {'code': 'MAX_PER_DAY', 'count': 2, 'max': 1},
          ],
        },
      ];
      await tester.tap(find.byKey(const Key('slot-d1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('more-candidates')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('candidate-Carol')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ignore and assign'));
      await tester.pumpAndSettle();
      expect(api.reasons.single, 'Confirmed by the scheduler');
      expect(find.text('User carol'), findsOneWidget);
    });

    testWidgets('swap a person with someone on another post and shift', (
      tester,
    ) async {
      final api = FakeSchedulesApi(
        sampleBoard(
          slots: [
            slot('x1', 'Shift 1', '06:00', '14:00', '2026-12-01', user: 'bob'),
            slot(
              'y1',
              'Night',
              '22:00',
              '06:00',
              '2026-12-01',
              post: 'Patrol',
              user: 'carol',
            ),
          ],
        ),
      );
      await pumpBoard(tester, api);
      await tester.tap(find.byKey(const Key('post-card-Main Gate')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('shift-card-Shift 1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('slot-menu-x1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Swap with another person'));
      await tester.pumpAndSettle();
      // The list names the other post, shift and day.
      expect(find.textContaining('Patrol · Night'), findsOneWidget);
      await tester.tap(find.byKey(const Key('swap-y1')));
      await tester.pumpAndSettle();
      expect(api.applied.single.single, {'op': 'swap', 'a': 'x1', 'b': 'y1'});
    });

    testWidgets('the grid is one tap away', (tester) async {
      final api = FakeSchedulesApi(sampleBoard());
      await pumpBoard(tester, api);
      await tester.tap(find.byKey(const Key('toggle-grid')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('slot-a1')), findsOneWidget);
    });
  });

  group('several duties in one schedule', () {
    ScheduleBoard twoDuties({String status = 'SHARED'}) => sampleBoard(
      status: status,
      slots: [
        slot('a1', 'Shift 1', '06:00', '14:00', '2026-12-01', user: 'me'),
        slot('a2', 'Shift 1', '06:00', '14:00', '2026-12-03', user: 'bob'),
        slot(
          'f1',
          'Morning',
          '08:00',
          '12:00',
          '2026-12-02',
          post: 'Reception',
          duty: 'Front Desk',
          user: 'carol',
        ),
        slot(
          'f2',
          'Morning',
          '08:00',
          '12:00',
          '2026-12-04',
          post: 'Reception',
          duty: 'Front Desk',
        ),
      ],
    );

    testWidgets(
      'members see the duties one by one, each with its title and dates',
      (tester) async {
        await pumpScreen(
          tester,
          const ScheduleBoardScreen(scheduleId: 's1', canEdit: false),
          api: FakeGroupsApi(),
          overrides: [
            schedulesApiProvider.overrideWithValue(
              FakeSchedulesApi(twoDuties()),
            ),
          ],
        );
        // The first duty: its title and its dates; the other duty is not mixed in.
        expect(find.byKey(const Key('duty-title')), findsOneWidget);
        expect(
          (tester.widget(find.byKey(const Key('duty-title'))) as Text).data,
          'Station Security · Dec 1 – Dec 3',
        );
        expect(find.text('User carol'), findsNothing);
        await tester.tap(find.byKey(const Key('duty-chip-Front Desk')));
        await tester.pumpAndSettle();
        expect(
          (tester.widget(find.byKey(const Key('duty-title'))) as Text).data,
          'Front Desk · Dec 2 – Dec 4',
        );
        expect(find.text('User carol'), findsOneWidget);
        expect(find.text('User bob'), findsNothing);
      },
    );

    testWidgets(
      'sharing lists each duty with its title, dates and how full it is',
      (tester) async {
        final api = FakeSchedulesApi(twoDuties(status: 'DRAFT'));
        await pumpScreen(
          tester,
          const ScheduleBoardScreen(scheduleId: 's1'),
          api: FakeGroupsApi(),
          overrides: [
            schedulesApiProvider.overrideWithValue(api),
            myDutiesApiProvider.overrideWithValue(_PreShareOnly()),
          ],
        );
        await tester.tap(find.byKey(const Key('share-bottom')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('share-duty-Station Security')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('share-duty-Front Desk')), findsOneWidget);
        expect(
          find.textContaining('Dec 1 – Dec 3 · 2 of 2 filled'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Dec 2 – Dec 4 · 1 of 2 filled'),
          findsOneWidget,
        );
      },
    );
  });

  group('new schedule: posts drop-down', () {
    testWidgets('the posts of a chosen duty can be hidden to make room', (
      tester,
    ) async {
      final api = FakeSchedulesApi(sampleBoard());
      final duties = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpScreen(
        tester,
        NewScheduleScreen(groupId: 'g1', today: DateTime.utc(2026, 12, 1)),
        api: FakeGroupsApi(),
        overrides: [
          schedulesApiProvider.overrideWithValue(api),
          dutiesApiProvider.overrideWithValue(duties),
        ],
      );
      await tester.tap(find.byKey(const Key('pick-duty-Station Security')));
      await tester.pumpAndSettle();
      // Open right after choosing: switches to enable or disable each post.
      expect(
        find.byKey(const Key('post-Station Security-Main Gate')),
        findsOneWidget,
      );
      expect(find.textContaining('posts on'), findsOneWidget);
      // Hide the posts: the room is free for the next duty.
      await tester.tap(find.text('Posts of Station Security'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('post-Station Security-Main Gate')),
        findsNothing,
      );
      // Open again.
      await tester.tap(find.text('Posts of Station Security'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('post-Station Security-Main Gate')),
        findsOneWidget,
      );
    });
  });
}

/// Only the pre-share check is needed here; anything else would be a mistake in the test.
class _PreShareOnly implements MyDutiesApi {
  @override
  Future<PreShareCheck> preShareCheck(String scheduleId) async =>
      const PreShareCheck(
        total: 4,
        filled: 3,
        unfilled: 1,
        needsReplacement: 0,
        withWarnings: 0,
        overAssigned: 0,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
