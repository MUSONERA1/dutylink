import 'package:dutylink/features/duties/routine.dart';
import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:dutylink/features/myduties/my_duties_models.dart';
import 'package:dutylink/features/myduties/my_duties_screen.dart';
import 'package:dutylink/features/myduties/notifications_screen.dart';
import 'package:dutylink/features/myduties/reminder_settings_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/schedules/post_assign_screens.dart';
import 'package:dutylink/features/schedules/schedule_board_screen.dart';
import 'package:dutylink/features/schedules/schedules_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';
import 'schedules_test.dart' show sampleBoard, slot;
import 'schedules_test_helpers.dart';

class FakeMyDutiesApi implements MyDutiesApi {
  final deleted = <String>[];

  @override
  Future<void> deleteNotifications(List<String>? ids) async {
    deleted.addAll(ids ?? ['all']);
    notes = ids == null ? [] : notes.where((n) => !ids.contains(n.id)).toList();
  }

  List<MyDuty> duties = [];
  List<AppNotification> notes = [];
  ReminderSettings settings = const ReminderSettings();
  PreShareCheck check = const PreShareCheck(
    total: 5,
    filled: 5,
    unfilled: 0,
    needsReplacement: 0,
    withWarnings: 0,
    overAssigned: 0,
  );
  final calls = <String>[];
  final ranges = <String>[];

  @override
  Future<List<MyDuty>> myDuties(DateTime from, DateTime to) async {
    ranges.add(
      '${from.toIso8601String().substring(0, 10)}..${to.toIso8601String().substring(0, 10)}',
    );
    return duties
        .where((d) => !d.date.isBefore(from) && !d.date.isAfter(to))
        .toList();
  }

  @override
  Future<ReminderSettings> reminderSettings() async => settings;

  @override
  Future<void> setReminderSettings(ReminderSettings s) async {
    calls.add(
      'settings:${s.eveningEnabled}:${s.eveningHour}:${s.hourBeforeEnabled}',
    );
    settings = s;
  }

  @override
  Future<List<AppNotification>> notifications() async => notes;

  @override
  Future<void> markRead(List<String>? ids) async {
    calls.add('read:${ids?.join(",") ?? "all"}');
    notes = [
      for (final n in notes)
        (ids == null || ids.contains(n.id))
            ? AppNotification(
                id: n.id,
                type: n.type,
                payload: n.payload,
                createdAt: n.createdAt,
                readAt: DateTime.utc(2026, 12, 1),
              )
            : n,
    ];
  }

  @override
  Future<PreShareCheck> preShareCheck(String scheduleId) async => check;

  @override
  Future<void> shareSchedule(String scheduleId) async =>
      calls.add('share:$scheduleId');
}

MyDuty duty(
  String post,
  String shift,
  String date,
  String start,
  String end, {
  String group = 'Station A',
  String color = '#1B3168',
  List<CoWorker> coWorkers = const [],
  DateTime? startsAt,
  DateTime? endsAt,
}) {
  final day = parseDay(date);
  final s = int.parse(start.substring(0, 2));
  final e = int.parse(end.substring(0, 2));
  return MyDuty(
    assignmentId: '$post-$shift-$date',
    scheduleId: 's1',
    groupId: 'g1',
    groupName: group,
    dutyName: 'Security',
    dutyColor: color,
    postName: post,
    shiftName: shift,
    date: day,
    // Local time = UTC in these tests.
    startsAt: startsAt ?? DateTime.utc(day.year, day.month, day.day, s),
    endsAt:
        endsAt ??
        DateTime.utc(day.year, day.month, day.day + (e < s ? 1 : 0), e),
    startLocal: start,
    endLocal: end,
    coWorkers: coWorkers,
  );
}

AppNotification note(
  String id,
  String type,
  Map<String, dynamic> payload, {
  bool read = false,
}) => AppNotification(
  id: id,
  type: type,
  payload: payload,
  createdAt: DateTime.utc(2026, 12, 1, 8),
  readAt: read ? DateTime.utc(2026, 12, 1, 9) : null,
);

Future<void> pumpMyDuties(
  WidgetTester tester,
  FakeMyDutiesApi api, {
  DateTime? now,
  Widget? screen,
}) => pumpScreen(
  tester,
  screen ?? const MyDutiesScreen(),
  api: FakeGroupsApi(),
  overrides: [
    myDutiesApiProvider.overrideWithValue(api),
    nowProvider.overrideWithValue(now ?? DateTime.utc(2026, 12, 1, 9)),
  ],
);

void main() {
  setUpAll(() => boardGridDefault = true);
  group('My Duties', () {
    testWidgets(
      'card: the next duty with a countdown, then the list with group labels',
      (tester) async {
        final api = FakeMyDutiesApi()
          ..duties = [
            duty(
              'Main Gate',
              'Shift 2',
              '2026-12-01',
              '14:00',
              '22:00',
              coWorkers: const [
                CoWorker(userId: 'u2', name: 'Dave', rankTitle: 'Sergeant'),
              ],
            ),
            duty(
              'Bridge',
              'Dawn',
              '2026-12-02',
              '06:00',
              '10:00',
              group: 'Night Patrol',
            ),
            duty('Roof', 'Late', '2026-12-05', '08:00', '12:00'),
          ];
        await pumpMyDuties(tester, api); // now = 1 Dec 09:00
        expect(find.text('Next duty'), findsOneWidget);
        expect(
          (tester.widget(find.byKey(const Key('today-card'))) as Text).data,
          'Main Gate · Shift 2',
        );
        expect(
          (tester.widget(find.byKey(const Key('countdown'))) as Text).data,
          'Starts in 5 h 0 min',
        );
        // The list: Today, Tomorrow and a date, each duty with its group.
        expect(find.text('Today'), findsWidgets);
        expect(find.text('Tomorrow'), findsOneWidget);
        expect(find.textContaining('14:00–22:00 · Station A'), findsOneWidget);
        expect(
          find.textContaining('06:00–10:00 · Night Patrol'),
          findsOneWidget,
        );
        expect(find.textContaining('Roof · Late'), findsOneWidget);
      },
    );

    testWidgets('on duty now shows until when; co-workers are listed', (
      tester,
    ) async {
      final api = FakeMyDutiesApi()
        ..duties = [
          duty(
            'Main Gate',
            'Shift 1',
            '2026-12-01',
            '06:00',
            '14:00',
            coWorkers: const [
              CoWorker(userId: 'u2', name: 'Dave', rankTitle: 'Sergeant'),
              CoWorker(userId: 'u3', name: 'Frank', groupName: 'Night Patrol'),
            ],
          ),
        ];
      await pumpMyDuties(tester, api);
      expect(find.text('On duty now'), findsOneWidget);
      expect(
        (tester.widget(find.byKey(const Key('countdown'))) as Text).data,
        'Until 14:00',
      );
      await tester.tap(find.textContaining('Main Gate · Shift 1').last);
      await tester.pumpAndSettle();
      expect(find.text('Working with you'), findsOneWidget);
      expect(find.text('Dave'), findsOneWidget);
      expect(find.text('Sergeant'), findsOneWidget);
      expect(
        find.text('Night Patrol'),
        findsOneWidget,
      ); // the co-worker's own group
    });

    testWidgets('countdown wording: minutes, hours and days', (tester) async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(countdownText(l10n, const Duration(seconds: 20)), '1 minute');
      expect(countdownText(l10n, const Duration(minutes: 45)), '45 minutes');
      expect(
        countdownText(l10n, const Duration(hours: 5, minutes: 7)),
        '5 h 7 min',
      );
      expect(countdownText(l10n, const Duration(hours: 49)), '2 days');
    });

    testWidgets('a duty across midnight keeps its start date', (tester) async {
      final api = FakeMyDutiesApi()
        ..duties = [duty('Patrol', 'Night', '2026-12-01', '22:00', '06:00')];
      await pumpMyDuties(
        tester,
        api,
        now: DateTime.utc(2026, 12, 2, 1),
      ); // in the middle of the night
      expect(find.text('On duty now'), findsOneWidget);
      expect(
        (tester.widget(find.byKey(const Key('countdown'))) as Text).data,
        'Until 06:00',
      );
    });

    testWidgets('nothing coming up', (tester) async {
      await pumpMyDuties(tester, FakeMyDutiesApi());
      expect(find.text('No duties coming up'), findsOneWidget);
      expect(find.text('No duties in this period.'), findsOneWidget);
    });

    testWidgets(
      'calendar: days with duties are marked, tap a day to see only it',
      (tester) async {
        final api = FakeMyDutiesApi()
          ..duties = [
            duty('Main Gate', 'Shift 2', '2026-12-03', '14:00', '22:00'),
            duty(
              'Bridge',
              'Dawn',
              '2026-12-10',
              '06:00',
              '10:00',
              group: 'Night Patrol',
            ),
          ];
        await pumpMyDuties(tester, api);
        await tester.tap(find.byKey(const Key('toggle-calendar')));
        await tester.pumpAndSettle();
        expect(find.text('December 2026'), findsOneWidget);
        expect(find.byKey(const Key('marker-3')), findsOneWidget);
        expect(find.byKey(const Key('marker-10')), findsOneWidget);
        expect(find.byKey(const Key('marker-4')), findsNothing);
        await tester.tap(find.byKey(const Key('calendar-day-10')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('duty-Bridge-Dawn-2026-12-10')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('duty-Main Gate-Shift 2-2026-12-03')),
          findsNothing,
        );
        // Next month is empty.
        await tester.tap(find.byKey(const Key('month-next')));
        await tester.pumpAndSettle();
        expect(find.text('January 2027'), findsOneWidget);
        expect(find.byKey(const Key('marker-3')), findsNothing);
        expect(find.text('No duties in this period.'), findsOneWidget);
      },
    );

    testWidgets('the bell shows the number of unread notifications', (
      tester,
    ) async {
      final api = FakeMyDutiesApi()
        ..notes = [
          note('n1', 'duty_assigned', const {}),
          note('n2', 'duty_reminder', const {}, read: true),
          note('n3', 'needs_replacement', const {}),
        ];
      await pumpMyDuties(tester, api);
      expect(find.text('2'), findsOneWidget);
    });
  });

  group('notifications', () {
    testWidgets('readable sentences, unread first emphasised, tap marks read', (
      tester,
    ) async {
      final api = FakeMyDutiesApi()
        ..notes = [
          note('n1', 'duty_assigned', const {
            'group_name': 'Station A',
            'count': 2,
            'first': {
              'post': 'Main Gate',
              'shift': 'Morning',
              'when': 'Tue 01 Dec 06:00-14:00',
            },
          }),
          note('n2', 'duty_reminder', const {
            'kind': 'EVENING',
            'post': 'Gate',
            'shift': 'Morning',
            'when': 'Wed 23 Dec 06:00-14:00',
            'group_name': 'Station A',
          }),
          note('n3', 'duty_reminder', const {
            'kind': 'HOUR',
            'post': 'Gate',
            'shift': 'Morning',
            'when': 'Wed 23 Dec 06:00-14:00',
            'group_name': 'Station A',
          }, read: true),
          note('n4', 'needs_replacement', const {}),
        ];
      await pumpMyDuties(tester, api, screen: const NotificationsScreen());
      expect(
        find.text(
          'Station A: you are on 2 duties. First: Main Gate · Morning (Tue 01 Dec 06:00-14:00).',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Tomorrow: Gate · Morning (Wed 23 Dec 06:00-14:00) in Station A.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Starting in about an hour'), findsOneWidget);
      expect(find.textContaining('needs a replacement'), findsOneWidget);
      await tester.tap(find.byKey(const Key('notification-n1')));
      await tester.pumpAndSettle();
      expect(api.calls, ['read:n1']);
      await tester.tap(find.byKey(const Key('mark-all-read')));
      await tester.pumpAndSettle();
      expect(api.calls.last, 'read:all');
    });

    testWidgets('empty', (tester) async {
      await pumpMyDuties(
        tester,
        FakeMyDutiesApi(),
        screen: const NotificationsScreen(),
      );
      expect(find.text('No notifications yet.'), findsOneWidget);
    });
  });

  group('reminder settings', () {
    testWidgets(
      'switch the evening reminder off, change the hour, switch the hour reminder off',
      (tester) async {
        final api = FakeMyDutiesApi();
        await pumpMyDuties(tester, api, screen: const ReminderSettingsScreen());
        await tester.tap(find.byKey(const Key('hour-switch')));
        await tester.pumpAndSettle();
        expect(api.calls.last, 'settings:true:20:false');
        await tester.tap(find.byKey(const Key('evening-switch')));
        await tester.pumpAndSettle();
        expect(api.calls.last, 'settings:false:20:false');
        // With the evening reminder off the hour cannot be changed.
        expect(
          tester
              .widget<ListTile>(find.byKey(const Key('evening-hour')))
              .enabled,
          isFalse,
        );
        await tester.tap(find.byKey(const Key('evening-switch')));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(DropdownButton<int>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('18:00').last);
        await tester.pumpAndSettle();
        expect(api.calls.last, 'settings:true:18:false');
      },
    );
  });

  group('sharing', () {
    Future<(FakeSchedulesApi, FakeMyDutiesApi)> openBoard(
      WidgetTester tester, {
      PreShareCheck? check,
    }) async {
      final schedules = FakeSchedulesApi(sampleBoard());
      final mine = FakeMyDutiesApi();
      if (check != null) mine.check = check;
      await pumpScreen(
        tester,
        const ScheduleBoardScreen(scheduleId: 's1'),
        api: FakeGroupsApi(),
        overrides: [
          schedulesApiProvider.overrideWithValue(schedules),
          myDutiesApiProvider.overrideWithValue(mine),
        ],
      );
      return (schedules, mine);
    }

    testWidgets(
      'the pre-share dialog lists problems; sharing needs a confirmation',
      (tester) async {
        final (_, mine) = await openBoard(
          tester,
          check: const PreShareCheck(
            total: 5,
            filled: 3,
            unfilled: 2,
            needsReplacement: 1,
            withWarnings: 2,
            overAssigned: 1,
          ),
        );
        await tester.tap(find.byKey(const Key('share')));
        await tester.pumpAndSettle();
        expect(find.text('Share this schedule?'), findsOneWidget);
        expect(
          (tester.widget(find.byKey(const Key('share-filled'))) as Text).data,
          '3 of 5 filled',
        );
        expect(find.text('2 slots are still empty.'), findsOneWidget);
        expect(
          find.text('1 person is booked twice at the same time.'),
          findsOneWidget,
        );
        expect(
          find.textContaining('2 assignments have warnings'),
          findsOneWidget,
        );
        expect(find.text('1 person needs a replacement.'), findsOneWidget);
        expect(find.byKey(const Key('share-good')), findsNothing);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(mine.calls, isEmpty);
        await tester.tap(find.byKey(const Key('share')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('share-confirm')));
        await tester.pumpAndSettle();
        expect(mine.calls, ['share:s1']);
        expect(find.textContaining('Shared with the group'), findsWidgets);
      },
    );

    testWidgets('a clean schedule says so', (tester) async {
      await openBoard(tester);
      await tester.tap(find.byKey(const Key('share')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('share-good')), findsOneWidget);
    });
  });

  group('member view of a shared schedule', () {
    final me = Profile(id: 'me', phoneE164: '+250788000001', displayName: 'Me');
    Future<void> openShared(WidgetTester tester) async {
      final board = sampleBoard(
        status: 'SHARED',
        slots: [
          slot('a1', 'Shift 1', '06:00', '14:00', '2026-12-01', user: 'me'),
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
          slot('c1', 'Shift 1', '06:00', '14:00', '2026-12-02', user: 'bob'),
        ],
      );
      await pumpScreen(
        tester,
        const ScheduleBoardScreen(scheduleId: 's1', canEdit: false),
        api: FakeGroupsApi(),
        overrides: [
          schedulesApiProvider.overrideWithValue(FakeSchedulesApi(board)),
          profileProvider.overrideWith((ref) async => me),
        ],
      );
    }

    testWidgets(
      'by day: everyone on each shift, my duty highlighted, open slots visible',
      (tester) async {
        await openShared(tester);
        expect(find.text('By day'), findsOneWidget);
        expect(find.byKey(const Key('my-duty-chip')), findsOneWidget);
        expect(find.text('User me'), findsOneWidget);
        expect(find.text('User bob'), findsNWidgets(2));
        expect(find.text('Open'), findsOneWidget);
        expect(find.byKey(const Key('save-draft')), findsNothing);
        expect(find.byKey(const Key('share')), findsNothing);
      },
    );

    testWidgets('by post and by person', (tester) async {
      await openShared(tester);
      await tester.tap(find.text('By post'));
      await tester.pumpAndSettle();
      expect(find.text('Station Security · Main Gate'), findsOneWidget);
      await tester.tap(find.text('By person'));
      await tester.pumpAndSettle();
      // I come first, with the number of my duties.
      expect(find.textContaining('User me (1)'), findsOneWidget);
      expect(find.textContaining('User bob (2)'), findsOneWidget);
    });
  });
}
