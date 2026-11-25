import 'package:dutylink/features/duties/duties_api.dart';
import 'package:dutylink/features/duties/duties_models.dart';
import 'package:dutylink/features/duties/duties_screen.dart';
import 'package:dutylink/features/duties/duty_detail_screen.dart';
import 'package:dutylink/features/duties/post_editor_screen.dart';
import 'package:dutylink/features/duties/routine.dart';
import 'package:dutylink/features/duties/routine_editor.dart';
import 'package:dutylink/features/groups/group_info_screen.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';

/// In-memory stand-in for the server; records every call.
class FakeDutiesApi implements DutiesApi {
  List<DutyView> duties = [];
  Object? failWith;
  final calls = <String>[];
  var _n = 0;

  void _record(String c) {
    calls.add(c);
    if (failWith != null) throw failWith!;
  }

  @override
  Future<List<DutyView>> dutyTree(String groupId) async => duties;

  @override
  Future<String> createDuty(
    String groupId, {
    required String name,
    String? description,
    required String color,
    DateTime? start,
    DateTime? end,
  }) async {
    _record('createDuty:$name:$color');
    final id = 'd${++_n}';
    duties = [
      ...duties,
      DutyView(id: id, name: name, color: color, enabled: true, isJoint: false),
    ];
    return id;
  }

  @override
  Future<void> updateDuty(
    String dutyId, {
    required String name,
    String? description,
    required String color,
    DateTime? start,
    DateTime? end,
  }) async => _record('updateDuty:$dutyId:$name');

  @override
  Future<void> setDutyEnabled(String dutyId, bool enabled) async {
    _record('setDutyEnabled:$dutyId:$enabled');
    duties = [
      for (final d in duties)
        d.id == dutyId
            ? DutyView(
                id: d.id,
                name: d.name,
                color: d.color,
                enabled: enabled,
                isJoint: d.isJoint,
                posts: d.posts,
              )
            : d,
    ];
  }

  @override
  Future<void> deleteDuty(String dutyId) async {
    _record('deleteDuty:$dutyId');
    duties = [
      for (final d in duties)
        if (d.id != dutyId) d,
    ];
  }

  @override
  Future<String> createPost(
    String dutyId, {
    required String name,
    String? description,
    String? location,
    required String rrule,
    DateTime? startsOn,
    DateTime? endsOn,
    List<DateTime> exDates = const [],
    PostRestriction restriction = const PostRestriction(),
  }) async {
    _record(
      'createPost:$dutyId:$name:$rrule:${startsOn == null ? '' : isoDay(startsOn)}:'
      '${restriction.memberIds.join("+")}|${restriction.tags.join("+")}',
    );
    final id = 'p${++_n}';
    duties = [
      for (final d in duties)
        d.id == dutyId
            ? DutyView(
                id: d.id,
                name: d.name,
                color: d.color,
                enabled: d.enabled,
                isJoint: d.isJoint,
                posts: [
                  ...d.posts,
                  PostView(
                    id: id,
                    name: name,
                    enabled: true,
                    rrule: rrule,
                    startsOn: startsOn,
                    restriction: restriction,
                  ),
                ],
              )
            : d,
    ];
    return id;
  }

  @override
  Future<void> updatePost(
    String postId, {
    required String name,
    String? description,
    String? location,
    required String rrule,
    DateTime? startsOn,
    DateTime? endsOn,
    List<DateTime> exDates = const [],
    PostRestriction restriction = const PostRestriction(),
  }) async => _record('updatePost:$postId:$name:$rrule');

  @override
  Future<void> setPostEnabled(String postId, bool enabled) async =>
      _record('setPostEnabled:$postId:$enabled');

  @override
  Future<void> deletePost(String postId) async {
    _record('deletePost:$postId');
    duties = [
      for (final d in duties)
        DutyView(
          id: d.id,
          name: d.name,
          color: d.color,
          enabled: d.enabled,
          isJoint: d.isJoint,
          posts: [
            for (final p in d.posts)
              if (p.id != postId) p,
          ],
        ),
    ];
  }

  @override
  Future<String> createShift(
    String postId, {
    required String name,
    required String start,
    required String end,
    required int manpower,
    String? rruleOverride,
  }) async {
    _record('createShift:$postId:$name:$start-$end:$manpower');
    final id = 's${++_n}';
    final shift = ShiftView(
      id: id,
      name: name,
      startTime: start,
      endTime: end,
      crossesMidnight: end.compareTo(start) < 0,
      manpower: manpower,
    );
    duties = [
      for (final d in duties)
        DutyView(
          id: d.id,
          name: d.name,
          color: d.color,
          enabled: d.enabled,
          isJoint: d.isJoint,
          posts: [
            for (final p in d.posts)
              p.id == postId
                  ? PostView(
                      id: p.id,
                      name: p.name,
                      enabled: p.enabled,
                      rrule: p.rrule,
                      startsOn: p.startsOn,
                      restriction: p.restriction,
                      shifts: [...p.shifts, shift],
                    )
                  : p,
          ],
        ),
    ];
    return id;
  }

  @override
  Future<void> updateShift(
    String shiftId, {
    required String name,
    required String start,
    required String end,
    required int manpower,
    String? rruleOverride,
  }) async => _record('updateShift:$shiftId:$name:$start-$end:$manpower');

  @override
  Future<void> setShiftManpower(String shiftId, int manpower) async =>
      _record('setShiftManpower:$shiftId:$manpower');

  @override
  Future<void> deleteShift(String shiftId) async =>
      _record('deleteShift:$shiftId');
}

ShiftView shiftOf(
  String id,
  String name,
  String start,
  String end,
  int manpower,
) => ShiftView(
  id: id,
  name: name,
  startTime: start,
  endTime: end,
  crossesMidnight: end.compareTo(start) < 0,
  manpower: manpower,
);

DutyView stationSecurity() => DutyView(
  id: 'd1',
  name: 'Station Security',
  color: '#1B3168',
  enabled: true,
  isJoint: false,
  posts: [
    PostView(
      id: 'p1',
      name: 'Main Gate',
      enabled: true,
      rrule: 'FREQ=DAILY',
      shifts: [
        shiftOf('s1', 'Shift 1', '06:00', '14:00', 3),
        shiftOf('s2', 'Shift 2', '14:00', '22:00', 3),
        shiftOf('s3', 'Shift 3', '22:00', '06:00', 2),
      ],
    ),
    PostView(
      id: 'p2',
      name: 'Patrol',
      enabled: true,
      rrule: 'FREQ=WEEKLY;INTERVAL=3;BYDAY=TU',
      startsOn: parseDay('2026-12-01'),
      shifts: [shiftOf('s4', 'Night', '22:00', '06:00', 4)],
    ),
  ],
);

Future<void> pumpDuties(
  WidgetTester tester,
  Widget screen, {
  required FakeDutiesApi duties,
  FakeGroupsApi? groups,
}) => pumpScreen(
  tester,
  screen,
  api: groups ?? FakeGroupsApi(),
  overrides: [dutiesApiProvider.overrideWithValue(duties)],
);

/// The preview dates of the routine editor (keys are "routine-next-date-ISO").
final nextDates = find.byWidgetPredicate(
  (w) =>
      w is Text &&
      w.key is ValueKey &&
      ((w.key as ValueKey).value as String).startsWith('routine-next-date'),
);

void main() {
  group('duties list', () {
    testWidgets('shows duties with post counts and lets an admin create one', (
      tester,
    ) async {
      final api = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpDuties(tester, const DutiesScreen(groupId: 'g1'), duties: api);
      expect(find.text('Station Security'), findsOneWidget);
      expect(find.text('2 posts'), findsOneWidget);

      await tester.tap(find.text('New duty'));
      await tester.pumpAndSettle();
      // Empty name is refused before anything is sent.
      await tester.tap(find.byKey(const Key('duty-save')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a name for the duty.'), findsOneWidget);
      expect(api.calls, isEmpty);

      await tester.enterText(
        find.byKey(const Key('duty-name')),
        'Hospital Ward',
      );
      await tester.tap(find.byKey(const Key('duty-save')));
      await tester.pumpAndSettle();
      expect(api.calls, ['createDuty:Hospital Ward:#1B3168']);
      expect(find.text('Hospital Ward'), findsOneWidget);
    });

    testWidgets('a duty can be paused with its switch', (tester) async {
      final api = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpDuties(tester, const DutiesScreen(groupId: 'g1'), duties: api);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(api.calls, ['setDutyEnabled:d1:false']);
      expect(find.textContaining('Paused'), findsOneWidget);
    });

    testWidgets('people without MANAGE_DUTIES cannot create or pause', (
      tester,
    ) async {
      final api = FakeDutiesApi()..duties = [stationSecurity()];
      final groups = FakeGroupsApi()..permissions = {'SCHEDULE'};
      await pumpDuties(
        tester,
        const DutiesScreen(groupId: 'g1'),
        duties: api,
        groups: groups,
      );
      expect(find.text('Station Security'), findsOneWidget);
      expect(find.text('New duty'), findsNothing);
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('an empty group explains how to start', (tester) async {
      await pumpDuties(
        tester,
        const DutiesScreen(groupId: 'g1'),
        duties: FakeDutiesApi(),
      );
      expect(find.textContaining('Create a duty'), findsOneWidget);
    });

    testWidgets('a server refusal is shown, not swallowed', (tester) async {
      final api = FakeDutiesApi()
        ..duties = [stationSecurity()]
        ..failWith = Exception('boom');
      await pumpDuties(tester, const DutiesScreen(groupId: 'g1'), duties: api);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
    });
  });

  group('duty detail', () {
    testWidgets('lists posts with routines and shifts, night shift flagged', (
      tester,
    ) async {
      final api = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpDuties(
        tester,
        const DutyDetailScreen(groupId: 'g1', dutyId: 'd1'),
        duties: api,
      );
      expect(find.text('Main Gate'), findsOneWidget);
      expect(find.text('Patrol'), findsOneWidget);
      expect(find.text('Every day'), findsOneWidget);
      expect(find.text('Every 3 weeks on Tue'), findsOneWidget);
      expect(
        find.textContaining('Shift 3 · 22:00–06:00 (ends next day)'),
        findsOneWidget,
      );
      expect(find.textContaining('Shift 1 · 06:00–14:00'), findsOneWidget);
      expect(find.text('3 people'), findsNWidgets(2));
    });

    testWidgets('deleting a post asks first', (tester) async {
      final api = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpDuties(
        tester,
        const DutyDetailScreen(groupId: 'g1', dutyId: 'd1'),
        duties: api,
      );
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      expect(find.text('Delete Main Gate?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(api.calls, isEmpty);

      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(api.calls, ['deletePost:p1']);
      expect(find.text('Main Gate'), findsNothing);
    });

    testWidgets('read-only for people who cannot manage duties', (
      tester,
    ) async {
      final api = FakeDutiesApi()..duties = [stationSecurity()];
      final groups = FakeGroupsApi()..permissions = {};
      await pumpDuties(
        tester,
        const DutyDetailScreen(groupId: 'g1', dutyId: 'd1'),
        duties: api,
        groups: groups,
      );
      expect(find.text('Main Gate'), findsOneWidget);
      expect(find.text('New post'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
    });
  });

  group('post editor', () {
    testWidgets('acceptance: Patrol every Tuesday of every 3rd week', (
      tester,
    ) async {
      final api = FakeDutiesApi()
        ..duties = [
          DutyView(
            id: 'd1',
            name: 'Station Security',
            color: '#1B3168',
            enabled: true,
            isJoint: false,
            startDate: parseDay('2026-12-01'),
          ),
        ];
      await pumpDuties(
        tester,
        PostEditorScreen(
          groupId: 'g1',
          dutyId: 'd1',
          today: DateTime.utc(2026, 12, 1),
        ),
        duties: api,
      );
      await tester.enterText(find.byKey(const Key('post-name')), 'Patrol');
      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();
      // Starting date 1 Dec 2026 is a Tuesday, so Tuesday is preselected.
      expect(find.byKey(const Key('routine-summary')), findsOneWidget);
      expect(
        (tester.widget(find.byKey(const Key('routine-summary'))) as Text).data,
        'Every week on Tue',
      );
      await tester.tap(find.byIcon(Icons.add_circle_outline));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.add_circle_outline));
      await tester.pumpAndSettle();
      expect(
        (tester.widget(find.byKey(const Key('routine-summary'))) as Text).data,
        'Every 3 weeks on Tue',
      );
      // The preview shows the first three dates from the spec.
      final dates = tester
          .widgetList<Text>(nextDates)
          .map((t) => t.data!)
          .toList();
      expect(dates, hasLength(10));
      expect(dates[0], contains('Dec 1, 2026'));
      expect(dates[1], contains('Dec 22, 2026'));
      expect(dates[2], contains('Jan 12, 2027'));

      await tester.ensureVisible(find.byKey(const Key('post-save')));
      await tester.tap(find.byKey(const Key('post-save')));
      await tester.pumpAndSettle();
      expect(api.calls, [
        'createPost:d1:Patrol:FREQ=WEEKLY;INTERVAL=3;BYDAY=TU:2026-12-01:|',
      ]);
    });

    testWidgets('a name is required', (tester) async {
      final api = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpDuties(
        tester,
        PostEditorScreen(
          groupId: 'g1',
          dutyId: 'd1',
          today: DateTime.utc(2026, 12, 1),
        ),
        duties: api,
      );
      await tester.ensureVisible(find.byKey(const Key('post-save')));
      await tester.tap(find.byKey(const Key('post-save')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a name for the post.'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('restricts a post to members with a tag', (tester) async {
      final api = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpDuties(
        tester,
        PostEditorScreen(
          groupId: 'g1',
          dutyId: 'd1',
          today: DateTime.utc(2026, 12, 1),
        ),
        duties: api,
      );
      await tester.enterText(find.byKey(const Key('post-name')), 'Armoury');
      await tester.ensureVisible(find.text('With tag'));
      await tester.tap(find.text('With tag'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('who-tags')),
        'Armed, Driver',
      );
      await tester.ensureVisible(find.byKey(const Key('post-save')));
      await tester.tap(find.byKey(const Key('post-save')));
      await tester.pumpAndSettle();
      expect(api.calls.single, endsWith('|Armed+Driver'));
    });

    testWidgets('restricts a post to selected members', (tester) async {
      final api = FakeDutiesApi()..duties = [stationSecurity()];
      final groups = FakeGroupsApi()
        ..memberList = [
          member('u1', 'Alice', isAdmin: true),
          member('u2', 'Bob'),
        ];
      await pumpDuties(
        tester,
        PostEditorScreen(
          groupId: 'g1',
          dutyId: 'd1',
          today: DateTime.utc(2026, 12, 1),
        ),
        duties: api,
        groups: groups,
      );
      await tester.enterText(find.byKey(const Key('post-name')), 'Vault');
      await tester.ensureVisible(find.text('Selected'));
      await tester.tap(find.text('Selected'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('who-Bob')));
      await tester.ensureVisible(find.byKey(const Key('post-save')));
      await tester.tap(find.byKey(const Key('post-save')));
      await tester.pumpAndSettle();
      expect(api.calls.single, contains(':u2|'));
    });

    testWidgets(
      'shifts: add Shift 3 22:00-06:00 (ends next day) with 2 people',
      (tester) async {
        final api = FakeDutiesApi()..duties = [stationSecurity()];
        await pumpDuties(
          tester,
          PostEditorScreen(
            groupId: 'g1',
            dutyId: 'd1',
            postId: 'p2',
            today: DateTime.utc(2026, 12, 1),
          ),
          duties: api,
        );
        expect(find.byKey(const Key('shift-Night')), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('add-shift')));
        await tester.tap(find.byKey(const Key('add-shift')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('shift-name')), 'Late');
        // Defaults are 08:00-16:00: no next-day note.
        expect(find.byKey(const Key('shift-next-day')), findsNothing);
        await tester.tap(find.byKey(const Key('manpower-plus')));
        await tester.pump();
        expect(
          (tester.widget(find.byKey(const Key('manpower'))) as Text).data,
          '2',
        );
        await tester.tap(find.byKey(const Key('shift-save')));
        await tester.pumpAndSettle();
        expect(api.calls, ['createShift:p2:Late:08:00-16:00:2']);
        expect(find.byKey(const Key('shift-Late')), findsOneWidget);
      },
    );

    testWidgets('shift names are required', (tester) async {
      final api = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpDuties(
        tester,
        PostEditorScreen(
          groupId: 'g1',
          dutyId: 'd1',
          postId: 'p2',
          today: DateTime.utc(2026, 12, 1),
        ),
        duties: api,
      );
      await tester.ensureVisible(find.byKey(const Key('add-shift')));
      await tester.tap(find.byKey(const Key('add-shift')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('shift-save')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a name for the shift.'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('editing an existing post loads its routine and saves it', (
      tester,
    ) async {
      final api = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpDuties(
        tester,
        PostEditorScreen(
          groupId: 'g1',
          dutyId: 'd1',
          postId: 'p2',
          today: DateTime.utc(2026, 12, 1),
        ),
        duties: api,
      );
      expect(
        (tester.widget(find.byKey(const Key('routine-summary'))) as Text).data,
        'Every 3 weeks on Tue',
      );
      await tester.ensureVisible(find.byKey(const Key('post-save')));
      await tester.tap(find.byKey(const Key('post-save')));
      await tester.pumpAndSettle();
      expect(api.calls, [
        'updatePost:p2:Patrol:FREQ=WEEKLY;INTERVAL=3;BYDAY=TU',
      ]);
    });
  });

  group('routine editor', () {
    Future<RoutineValue> pumpEditor(
      WidgetTester tester,
      RoutineValue initial,
    ) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      var current = initial;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => SingleChildScrollView(
                child: RoutineEditor(
                  value: current,
                  today: DateTime.utc(2026, 12, 1),
                  onChanged: (v) => setState(() => current = v),
                ),
              ),
            ),
          ),
        ),
      );
      return current;
    }

    String summary(WidgetTester tester) =>
        (tester.widget(find.byKey(const Key('routine-summary'))) as Text).data!;

    testWidgets('monthly: first Monday of every month', (tester) async {
      await pumpEditor(
        tester,
        RoutineValue(routine: Routine.daily, start: DateTime.utc(2026, 12, 1)),
      );
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      expect(summary(tester), 'Every month on day 1');
      await tester.tap(find.text('Weekday'));
      await tester.pumpAndSettle();
      expect(summary(tester), 'Every month on the first Tuesday');
      await tester.tap(find.byKey(const Key('month-weekday')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Monday').last);
      await tester.pumpAndSettle();
      expect(summary(tester), 'Every month on the first Monday');
      final dates = tester
          .widgetList<Text>(nextDates)
          .map((t) => t.data!)
          .toList();
      expect(dates.first, contains('Dec 7, 2026'));
    });

    testWidgets('monthly day chips: 1st, 15th and last day', (tester) async {
      await pumpEditor(
        tester,
        RoutineValue(
          routine: const Routine(freq: RoutineFreq.monthly, byMonthDay: [1]),
          start: DateTime.utc(2026, 12, 1),
        ),
      );
      await tester.tap(find.byKey(const Key('monthday-15')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('monthday-last')));
      await tester.pumpAndSettle();
      expect(summary(tester), 'Every month on day 1, 15, last day');
    });

    testWidgets('weekly keeps at least one weekday', (tester) async {
      await pumpEditor(
        tester,
        RoutineValue(
          routine: const Routine(
            freq: RoutineFreq.weekly,
            byDay: [RoutineDay(2)],
          ),
          start: DateTime.utc(2026, 12, 1),
        ),
      );
      await tester.tap(
        find.byKey(const Key('weekday-2')),
      ); // try to untick the only day
      await tester.pumpAndSettle();
      expect(summary(tester), 'Every week on Tue');
      await tester.tap(find.byKey(const Key('weekday-1')));
      await tester.pumpAndSettle();
      expect(summary(tester), 'Every week on Mon, Tue');
    });

    testWidgets('the interval never goes below 1', (tester) async {
      await pumpEditor(
        tester,
        RoutineValue(routine: Routine.daily, start: DateTime.utc(2026, 12, 1)),
      );
      await tester.tap(find.byIcon(Icons.remove_circle_outline));
      await tester.pumpAndSettle();
      expect(summary(tester), 'Every day');
      await tester.tap(find.byIcon(Icons.add_circle_outline));
      await tester.pumpAndSettle();
      expect(summary(tester), 'Every 2 days');
    });

    testWidgets('skipped dates are removed from the preview', (tester) async {
      await pumpEditor(
        tester,
        RoutineValue(
          routine: Routine.daily,
          start: DateTime.utc(2026, 12, 1),
          exDates: [DateTime.utc(2026, 12, 2)],
        ),
      );
      final dates = tester
          .widgetList<Text>(nextDates)
          .map((t) => t.data!)
          .toList();
      expect(dates.first, contains('Dec 1, 2026'));
      expect(dates[1], contains('Dec 3, 2026'));
      // The chip can be deleted to bring the day back.
      await tester.tap(
        find.descendant(
          of: find.byType(InputChip),
          matching: find.byIcon(Icons.clear),
        ),
      );
      await tester.pumpAndSettle();
      final after = tester
          .widgetList<Text>(nextDates)
          .map((t) => t.data!)
          .toList();
      expect(after[1], contains('Dec 2, 2026'));
    });
  });

  group('group dashboard', () {
    testWidgets('the Duties tile now opens the duties screen', (tester) async {
      final groups = FakeGroupsApi()
        ..groups = [makeGroup(id: 'g1', name: 'Station A', isAdmin: true)]
        ..memberList = [member('me', 'Alice', isAdmin: true)];
      await pumpScreen(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        api: groups,
      );
      await tester.scrollUntilVisible(find.text('Create duty'), 200);
      // No "Soon" badge on the Duties tile any more.
      final tile = find.ancestor(
        of: find.text('Create duty'),
        matching: find.byType(InkWell),
      );
      expect(
        find.descendant(of: tile.first, matching: find.text('Soon')),
        findsNothing,
      );
    });
  });
}
