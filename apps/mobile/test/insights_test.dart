import 'dart:io';
import 'dart:typed_data';

import 'package:dutylink/features/duties/routine.dart';
import 'package:dutylink/features/insights/insights_api.dart';
import 'package:dutylink/features/insights/schedule_tools.dart';
import 'package:dutylink/features/insights/stats_screens.dart';
import 'package:dutylink/features/insights/swaps_screen.dart';
import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/features/myduties/my_duties_models.dart';
import 'package:dutylink/features/myduties/my_duties_screen.dart';
import 'package:dutylink/features/myduties/notifications_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/schedules/post_assign_screens.dart';
import 'package:dutylink/features/schedules/schedule_board_screen.dart';
import 'package:dutylink/features/schedules/schedules_api.dart';
import 'package:dutylink/features/schedules/schedules_models.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';
import 'schedules_test.dart' show sampleBoard, slot;
import 'schedules_test_helpers.dart';

class FakeInsightsApi implements InsightsApi {
  List<UnscheduledMember> unscheduledList = [];
  MemberStats? stats;
  List<MemberStatsRow> rows = [];
  List<SwapCandidate> candidates = [];
  List<SwapRequestView> mine = [];
  List<SwapRequestView> inbox = [];
  List<ScheduleRevision> revs = [];
  final calls = <String>[];
  int? lastDays;

  @override
  Future<List<UnscheduledMember>> unscheduled(String scheduleId) async =>
      unscheduledList;

  @override
  Future<MemberStats> memberStats(
    String groupId,
    String userId,
    DateTime from,
    DateTime to,
  ) async {
    lastDays = to.difference(from).inDays + 1;
    calls.add('stats:$userId');
    return stats!;
  }

  @override
  Future<List<MemberStatsRow>> groupStats(
    String groupId,
    DateTime from,
    DateTime to,
  ) async {
    lastDays = to.difference(from).inDays + 1;
    return rows;
  }

  @override
  Future<List<SwapCandidate>> swapCandidates(String assignmentId) async =>
      candidates;

  @override
  Future<void> requestSwap(
    String assignmentId,
    String targetUser, {
    String? targetAssignment,
    String? note,
  }) async => calls.add(
    'request:$assignmentId:$targetUser:${targetAssignment ?? ''}:${note ?? ''}',
  );

  @override
  Future<void> respondSwap(String swapId, bool accept) async =>
      calls.add('respond:$swapId:$accept');

  @override
  Future<void> cancelSwap(String swapId) async => calls.add('cancel:$swapId');

  @override
  Future<void> decideSwap(
    String swapId,
    bool approve, {
    String? comment,
  }) async => calls.add('decide:$swapId:$approve');

  @override
  Future<List<SwapRequestView>> swaps(
    String groupId, {
    required bool inbox,
  }) async => inbox ? this.inbox : mine;

  @override
  Future<List<ScheduleRevision>> revisions(String scheduleId) async => revs;
}

final me = Profile(id: 'me', phoneE164: '+250788000001', displayName: 'Me');

SwapRequestView swap(
  String id,
  String status, {
  String requester = 'me',
  String target = 'u2',
  bool exchange = false,
  String? comment,
}) => SwapRequestView(
  id: id,
  status: status,
  requesterId: requester,
  requesterName: requester == 'me' ? 'Me' : 'Dave',
  targetId: target,
  targetName: target == 'me' ? 'Me' : 'Erin',
  givePost: 'Gate',
  giveShift: 'Day',
  giveDate: parseDay('2026-12-04'),
  giveStart: '08:00',
  giveEnd: '16:00',
  takePost: exchange ? 'Roof' : null,
  takeShift: exchange ? 'Look-out' : null,
  takeDate: exchange ? parseDay('2026-12-05') : null,
  takeStart: exchange ? '10:00' : null,
  takeEnd: exchange ? '14:00' : null,
  decisionComment: comment,
);

Future<void> pumpInsights(
  WidgetTester tester,
  Widget screen,
  FakeInsightsApi api, {
  FakeGroupsApi? groups,
  List<Override> extra = const [],
}) => pumpScreen(
  tester,
  screen,
  api: groups ?? FakeGroupsApi(),
  overrides: [
    insightsApiProvider.overrideWithValue(api),
    profileProvider.overrideWith((ref) async => me),
    ...extra,
  ],
);

MemberStats sampleStats() => MemberStats(
  userId: 'u1',
  name: 'Dave',
  from: DateTime.utc(2026, 11, 1),
  to: DateTime.utc(2026, 11, 30),
  timesScheduled: 5,
  daysNotScheduled: 25,
  hours: 36,
  perPost: const [(post: 'Gate', count: 4), (post: 'Roof', count: 1)],
  tasksDone: 2,
  tasksOverdue: 1,
  currentStatus: 'BREAK',
  lastDutyAt: DateTime.utc(2026, 11, 20, 14),
);

void main() {
  setUpAll(() => boardGridDefault = true);
  group('statistics', () {
    testWidgets(
      'the group table with a period filter; tap a person for the details',
      (tester) async {
        final api = FakeInsightsApi()
          ..rows = [
            MemberStatsRow(
              userId: 'u1',
              displayName: 'Dave',
              timesScheduled: 5,
              hours: 36,
              daysNotScheduled: 25,
              tasksDone: 2,
              tasksOverdue: 1,
            ),
            MemberStatsRow(
              userId: 'u2',
              displayName: 'Erin',
              timesScheduled: 1,
              hours: 8,
              daysNotScheduled: 29,
              tasksDone: 0,
              tasksOverdue: 0,
            ),
          ];
        await pumpInsights(tester, const GroupStatsScreen(groupId: 'g1'), api);
        expect(find.text('5 duties · 36.0 h · 25 free days'), findsOneWidget);
        expect(find.text('1 duty · 8.0 h · 29 free days'), findsOneWidget);
        expect(api.lastDays, 30);
        await tester.tap(find.byKey(const Key('period-7')));
        await tester.pumpAndSettle();
        expect(api.lastDays, 7);
        await tester.tap(find.byKey(const Key('period-90')));
        await tester.pumpAndSettle();
        expect(api.lastDays, 90);
      },
    );

    testWidgets('a person: cards, per-post bars, tasks, last duty and status', (
      tester,
    ) async {
      final api = FakeInsightsApi()..stats = sampleStats();
      await pumpInsights(
        tester,
        const MemberStatsScreen(groupId: 'g1', userId: 'u1'),
        api,
      );
      expect(find.text('Dave'), findsOneWidget);
      String card(String key) =>
          ((tester.widget(
                    find
                        .descendant(
                          of: find.byKey(Key(key)),
                          matching: find.byType(Text),
                        )
                        .first,
                  ))
                  as Text)
              .data!;
      expect(card('stat-scheduled'), '5');
      expect(card('stat-hours'), '36.0');
      expect(card('stat-free'), '25');
      expect(card('stat-done'), '2');
      expect(card('stat-overdue'), '1');
      expect(
        (tester.widget(find.byKey(const Key('stat-status'))) as Text).data,
        'On a break',
      );
      expect(find.byKey(const Key('post-Gate')), findsOneWidget);
      expect(find.byKey(const Key('post-Roof')), findsOneWidget);
      expect(find.textContaining('2026'), findsWidgets);
      await tester.tap(find.byKey(const Key('period-7')));
      await tester.pumpAndSettle();
      expect(api.lastDays, 7);
    });

    testWidgets('a person never scheduled says so; a refusal is shown', (
      tester,
    ) async {
      final api = FakeInsightsApi()
        ..stats = MemberStats(
          userId: 'u3',
          name: 'Frank',
          from: DateTime.utc(2026, 11, 1),
          to: DateTime.utc(2026, 11, 30),
          timesScheduled: 0,
          daysNotScheduled: 30,
          hours: 0,
          perPost: const [],
          tasksDone: 0,
          tasksOverdue: 0,
          currentStatus: 'NORMAL',
        );
      await pumpInsights(
        tester,
        const MemberStatsScreen(groupId: 'g1', userId: 'u3'),
        api,
      );
      expect(find.text('No duty yet'), findsOneWidget);
      expect(find.text('Duties per post'), findsNothing);
    });
  });

  group('swaps', () {
    testWidgets('the colleague accepts or declines', (tester) async {
      final api = FakeInsightsApi()
        ..mine = [
          swap('s1', 'PENDING_TARGET', requester: 'u9', target: 'me'),
          swap(
            's2',
            'PENDING_TARGET',
            requester: 'u9',
            target: 'me',
            exchange: true,
          ),
        ];
      await pumpInsights(
        tester,
        const SwapsScreen(groupId: 'g1'),
        api,
        groups: FakeGroupsApi()..permissions = {},
      );
      expect(find.text('Dave hands a duty to Me'), findsOneWidget);
      expect(find.text('Dave and Me exchange duties'), findsOneWidget);
      expect(find.textContaining('⇄ Roof · Look-out'), findsOneWidget);
      expect(find.text('Waiting for the colleague'), findsNWidgets(2));
      await tester.tap(find.byKey(const Key('accept-swap-s1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('decline-swap-s2')));
      await tester.pumpAndSettle();
      expect(api.calls, ['respond:s1:true', 'respond:s2:false']);
      // Members without scheduling rights have no inbox tab.
      expect(find.text('To approve'), findsNothing);
    });

    testWidgets('the person who asked can cancel; others have no buttons', (
      tester,
    ) async {
      final api = FakeInsightsApi()
        ..mine = [
          swap('s1', 'PENDING_TARGET'),
          swap('s2', 'APPROVED', comment: 'Fine'),
        ];
      await pumpInsights(
        tester,
        const SwapsScreen(groupId: 'g1'),
        api,
        groups: FakeGroupsApi()..permissions = {},
      );
      expect(find.byKey(const Key('accept-swap-s1')), findsNothing);
      await tester.tap(find.byKey(const Key('cancel-swap-s1')));
      await tester.pumpAndSettle();
      expect(api.calls, ['cancel:s1']);
      expect(find.byKey(const Key('cancel-swap-s2')), findsNothing);
      expect(find.text('Approved · Fine'), findsOneWidget);
    });

    testWidgets('the scheduler approves or rejects in the inbox', (
      tester,
    ) async {
      final api = FakeInsightsApi()
        ..mine = []
        ..inbox = [
          swap('s1', 'PENDING_SCHEDULER', requester: 'u9'),
          swap('s2', 'PENDING_SCHEDULER', requester: 'u9'),
        ];
      await pumpInsights(tester, const SwapsScreen(groupId: 'g1'), api);
      await tester.tap(find.text('To approve'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('approve-swap-s1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reject-swap-s2')));
      await tester.pumpAndSettle();
      expect(api.calls, ['decide:s1:true', 'decide:s2:false']);
    });

    testWidgets('a rule that breaks the swap is shown to the scheduler', (
      tester,
    ) async {
      final api = _Refusing()
        ..inbox = [swap('s1', 'PENDING_SCHEDULER', requester: 'u9')];
      await pumpInsights(tester, const SwapsScreen(groupId: 'g1'), api);
      await tester.tap(find.text('To approve'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('approve-swap-s1')));
      await tester.pumpAndSettle();
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
    });

    testWidgets('request a swap from My Duties: take over, or exchange', (
      tester,
    ) async {
      final api = FakeInsightsApi()
        ..candidates = [
          SwapCandidate(
            userId: 'u2',
            displayName: 'Erin',
            rankTitle: 'Corporal',
            duties: [
              SwapDuty(
                assignmentId: 'a-erin',
                post: 'Roof',
                shift: 'Look-out',
                date: parseDay('2026-12-05'),
                start: '10:00',
                end: '14:00',
              ),
            ],
          ),
          const SwapCandidate(userId: 'u3', displayName: 'Frank'),
        ];
      final duty = MyDuty(
        assignmentId: 'a-me',
        scheduleId: 's1',
        groupId: 'g1',
        groupName: 'Station A',
        dutyName: 'Security',
        dutyColor: '#1B3168',
        postName: 'Gate',
        shiftName: 'Day',
        date: parseDay('2026-12-04'),
        startsAt: DateTime.utc(2026, 12, 4, 6),
        endsAt: DateTime.utc(2026, 12, 4, 14),
        startLocal: '08:00',
        endLocal: '16:00',
      );
      await pumpInsights(
        tester,
        const MyDutiesScreen(),
        api,
        extra: [
          nowProvider.overrideWithValue(DateTime.utc(2026, 12, 1, 9)),
          myDutiesApiProvider.overrideWithValue(_Mine([duty])),
        ],
      );
      await tester.tap(find.text('Gate · Day').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('swap-a-me')));
      await tester.pumpAndSettle();
      expect(find.text('Request a swap'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('swap-note')), 'Dentist');
      await tester.tap(find.byKey(const Key('swap-with-Erin')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('exchange-Erin-a-erin')));
      await tester.pumpAndSettle();
      expect(api.calls, ['request:a-me:u2:a-erin:Dentist']);
      expect(find.text('Swap request sent.'), findsOneWidget);
    });

    testWidgets('a duty that already started has no swap button', (
      tester,
    ) async {
      final duty = MyDuty(
        assignmentId: 'a-me',
        scheduleId: 's1',
        groupId: 'g1',
        groupName: 'Station A',
        dutyName: 'Security',
        dutyColor: '#1B3168',
        postName: 'Gate',
        shiftName: 'Day',
        date: parseDay('2026-12-01'),
        startsAt: DateTime.utc(2026, 12, 1, 6),
        endsAt: DateTime.utc(2026, 12, 1, 14),
        startLocal: '08:00',
        endLocal: '16:00',
      );
      await pumpInsights(
        tester,
        const MyDutiesScreen(),
        FakeInsightsApi(),
        extra: [
          nowProvider.overrideWithValue(DateTime.utc(2026, 12, 1, 9)),
          myDutiesApiProvider.overrideWithValue(_Mine([duty])),
        ],
      );
      await tester.tap(find.text('Gate · Day').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('swap-a-me')), findsNothing);
    });
  });

  group('board tools', () {
    ScheduleBoard shared({int revision = 2}) => ScheduleBoard(
      id: 's1',
      groupId: 'g1',
      name: 'Week 1 Dec',
      status: 'SHARED',
      periodType: 'WEEKLY',
      startDate: DateTime.utc(2026, 12, 1),
      endDate: DateTime.utc(2026, 12, 2),
      revision: 5,
      publishedRevision: revision,
      timezone: 'Africa/Kigali',
      slots: [
        BoardSlot(
          id: 'a1',
          dutyName: 'Security',
          dutyColor: '#1B3168',
          postName: 'Main Gate',
          shiftName: 'Shift 1',
          date: DateTime.utc(2026, 12, 1),
          unit: 1,
          startsAt: DateTime.utc(2026, 12, 1, 4),
          endsAt: DateTime.utc(2026, 12, 1, 12),
          startLocal: '06:00',
          endLocal: '14:00',
          locked: false,
          needsReplacement: false,
          userId: 'bob',
          userName: 'Bob',
          changedRev: revision,
        ),
        BoardSlot(
          id: 'a2',
          dutyName: 'Security',
          dutyColor: '#1B3168',
          postName: 'Main Gate',
          shiftName: 'Shift 1',
          date: DateTime.utc(2026, 12, 1),
          unit: 2,
          startsAt: DateTime.utc(2026, 12, 1, 4),
          endsAt: DateTime.utc(2026, 12, 1, 12),
          startLocal: '06:00',
          endLocal: '14:00',
          locked: false,
          needsReplacement: false,
          userId: 'carol',
          userName: 'Carol',
          changedRev: 1,
        ),
      ],
    );

    Future<FakeSchedulesApi> open(
      WidgetTester tester,
      ScheduleBoard board, {
      bool canEdit = true,
      FakeInsightsApi? insights,
    }) async {
      final api = FakeSchedulesApi(board);
      await pumpScreen(
        tester,
        ScheduleBoardScreen(scheduleId: 's1', canEdit: canEdit),
        api: FakeGroupsApi(),
        overrides: [
          schedulesApiProvider.overrideWithValue(api),
          insightsApiProvider.overrideWithValue(insights ?? FakeInsightsApi()),
          profileProvider.overrideWith((ref) async => me),
        ],
      );
      return api;
    }

    testWidgets(
      'a scheduler edits a shared schedule: the grid appears, changed slots are badged',
      (tester) async {
        final api = await open(tester, shared());
        // First the read-only viewer, with the changed person marked.
        expect(find.byKey(const Key('changed-chip')), findsOneWidget);
        expect(find.byKey(const Key('slot-a1')), findsNothing);
        await tester.tap(find.byKey(const Key('edit-shared')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('editing-shared-banner')), findsOneWidget);
        expect(find.byKey(const Key('slot-a1')), findsOneWidget);
        expect(
          find.byKey(const Key('changed-badge')),
          findsOneWidget,
        ); // only the slot of the latest revision
        await tester.longPress(find.byKey(const Key('slot-a2')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('menu-remove')));
        await tester.pumpAndSettle();
        expect(api.applied.last.single, {'op': 'remove', 'slot': 'a2'});
        await tester.tap(find.byKey(const Key('edit-shared')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('slot-a1')), findsNothing);
      },
    );

    testWidgets('members cannot edit a shared schedule', (tester) async {
      await open(tester, shared(), canEdit: false);
      expect(find.byKey(const Key('edit-shared')), findsNothing);
      expect(find.byKey(const Key('revisions')), findsOneWidget);
      expect(find.byKey(const Key('export-pdf')), findsOneWidget);
    });

    testWidgets('a first revision has no changed marks', (tester) async {
      await open(tester, shared(revision: 1));
      expect(find.byKey(const Key('changed-chip')), findsNothing);
    });

    testWidgets('Not scheduled lists members and puts one on an open slot', (
      tester,
    ) async {
      final insights = FakeInsightsApi()
        ..unscheduledList = [
          UnscheduledMember(
            userId: 'erin',
            displayName: 'Erin',
            availability: 'AVAILABLE',
            rankTitle: 'Corporal',
          ),
          UnscheduledMember(
            userId: 'frank',
            displayName: 'Frank',
            availability: 'SICK',
            offUntil: DateTime.utc(2026, 12, 3),
          ),
        ];
      final api = await open(tester, sampleBoard(), insights: insights);
      await tester.tap(find.byKey(const Key('not-scheduled')));
      await tester.pumpAndSettle();
      expect(find.text('Not scheduled (2)'), findsOneWidget);
      expect(find.text('Corporal · Available'), findsOneWidget);
      expect(find.text('Sick'), findsOneWidget);
      await tester.tap(find.byKey(const Key('assign-Erin')));
      await tester.pumpAndSettle();
      expect(find.text('Which open slot?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('open-a1')));
      await tester.pumpAndSettle();
      expect(api.applied.last.single, {
        'op': 'assign',
        'slot': 'a1',
        'user': 'erin',
      });
    });

    testWidgets('revisions, newest first, with the diff', (tester) async {
      final api = FakeInsightsApi()
        ..revs = [
          ScheduleRevision(
            number: 3,
            createdAt: DateTime.utc(2026, 12, 2, 8),
            byName: 'Bob',
            added: 0,
            removed: 1,
            changes: [
              RevisionChange(
                post: 'Gate',
                shift: 'Day',
                date: parseDay('2026-12-02'),
                from: 'Frank',
              ),
            ],
          ),
          ScheduleRevision(
            number: 2,
            createdAt: DateTime.utc(2026, 12, 1, 8),
            byName: 'Bob',
            added: 1,
            removed: 1,
            changes: [
              RevisionChange(
                post: 'Gate',
                shift: 'Day',
                date: parseDay('2026-12-01'),
                from: 'Dave',
                to: 'Carol',
              ),
            ],
          ),
        ];
      await pumpInsights(tester, const RevisionsScreen(scheduleId: 's1'), api);
      expect(find.text('Revision 3'), findsOneWidget);
      expect(find.text('Revision 2'), findsOneWidget);
      expect(find.textContaining('Bob · 0 added · 1 removed'), findsOneWidget);
      expect(
        find.text('Frank → Open'),
        findsOneWidget,
      ); // revision 3 is expanded
      await tester.tap(find.text('Revision 2'));
      await tester.pumpAndSettle();
      expect(find.text('Dave → Carol'), findsOneWidget);
    });

    testWidgets('no revisions yet', (tester) async {
      await pumpInsights(
        tester,
        const RevisionsScreen(scheduleId: 's1'),
        FakeInsightsApi(),
      );
      expect(find.textContaining('has not been changed'), findsOneWidget);
    });
  });

  group('PDF export', () {
    test('an A4 landscape PDF with the schedule', () async {
      final board = sampleBoard(
        status: 'SHARED',
        slots: [
          slot('a1', 'Shift 1', '06:00', '14:00', '2026-12-01', user: 'bob'),
          slot('a2', 'Shift 1', '06:00', '14:00', '2026-12-01', unit: 2),
          slot(
            'b1',
            'Night',
            '22:00',
            '06:00',
            '2026-12-02',
            post: 'Patrol',
            user: 'carol',
          ),
        ],
      );
      final bytes = await buildSchedulePdf(board);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1500));
      // A4 landscape: the page box is 842 x 595 points.
      final text = String.fromCharCodes(bytes);
      expect(text, contains('MediaBox[0 0 841.88976 595.27559]'));
    });

    test('a month prints as one table per week, still readable', () async {
      final month = [
        for (var d = 1; d <= 31; d++)
          slot(
            'm$d',
            'Shift 1',
            '06:00',
            '14:00',
            '2027-01-${d.toString().padLeft(2, '0')}',
          ),
      ];
      final board = ScheduleBoard(
        id: 's-month',
        groupId: 'g1',
        name: 'January',
        status: 'SHARED',
        periodType: 'MONTHLY',
        startDate: DateTime.utc(2027, 1, 1),
        endDate: DateTime.utc(2027, 1, 31),
        revision: 0,
        timezone: 'Africa/Kigali',
        slots: month,
      );
      final bytes = await buildSchedulePdf(board);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      // Five tables (7, 7, 7, 7 and 3 days) instead of one with 31 columns.
      final days = [for (var d = 1; d <= 31; d++) DateTime.utc(2027, 1, d)];
      expect(weeksOf(days).map((w) => w.length), [7, 7, 7, 7, 3]);
      expect(weeksOf(days)[1].first, DateTime.utc(2027, 1, 8));
      expect(weeksOf(days.sublist(0, 7)), hasLength(1));
    });

    test(
      'names with accents and Kinyarwanda letters use the bundled Unicode font',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        final regular = File(
          'assets/fonts/NotoSans-Regular.ttf',
        ).readAsBytesSync();
        final bold = File('assets/fonts/NotoSans-Bold.ttf').readAsBytesSync();
        final board = sampleBoard(
          status: 'SHARED',
          slots: [
            slot(
              'a1',
              'Shift 1',
              '06:00',
              '14:00',
              '2026-12-01',
            ).copyForPdf('Mukamana Éloïse Ntwari Ngoga'),
          ],
        );
        final bytes = await buildSchedulePdf(
          board,
          regular: ByteData.sublistView(regular),
          bold: ByteData.sublistView(bold),
        );
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        // The Unicode font is embedded (the built-in Helvetica would drop the accents).
        expect(String.fromCharCodes(bytes), contains('NotoSans'));
      },
    );

    test('a long schedule still produces a valid PDF', () async {
      final slots = [
        for (var d = 1; d <= 7; d++)
          for (var u = 1; u <= 20; u++)
            slot(
              's$d-$u',
              'Shift $u',
              '06:00',
              '14:00',
              '2026-12-0$d',
              post: 'Post ${u % 5}',
              unit: u,
              user: 'u$u',
            ),
      ];
      final bytes = await buildSchedulePdf(
        ScheduleBoard(
          id: 's',
          groupId: 'g',
          name: 'Big week',
          status: 'SHARED',
          periodType: 'WEEKLY',
          startDate: DateTime.utc(2026, 12, 1),
          endDate: DateTime.utc(2026, 12, 7),
          revision: 1,
          timezone: 'UTC',
          slots: slots,
        ),
      );
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  });

  test('notification sentences for swaps and revisions', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    AppNotification n(String type, Map<String, dynamic> p) => AppNotification(
      id: '1',
      type: type,
      payload: p,
      createdAt: DateTime.utc(2026, 12, 1),
    );
    expect(
      notificationText(
        l10n,
        n('swap_request', {'from': 'Dave', 'post': 'Gate', 'shift': 'Day'}),
      ),
      'Dave asks you to take a duty: Gate · Day.',
    );
    expect(
      notificationText(l10n, n('swap_answered', {'accepted': true})),
      'Your swap request was approved.',
    );
    expect(
      notificationText(l10n, n('swap_answered', {'accepted': false})),
      'Your swap request was rejected.',
    );
    expect(
      notificationText(l10n, n('swap_waiting', {})),
      'A swap request is waiting for your approval.',
    );
    expect(
      notificationText(
        l10n,
        n('schedule_revised', {
          'schedule_name': 'Week 1',
          'revision': 2,
          'changes': [
            {
              'kind': 'ADDED',
              'post': 'Gate',
              'shift': 'Day',
              'when': 'Tue 01 Dec 08:00-16:00',
            },
            {
              'kind': 'REMOVED',
              'post': 'Roof',
              'shift': 'Look-out',
              'when': 'Wed 02 Dec 10:00-14:00',
            },
          ],
        }),
      ),
      'Schedule "Week 1" changed (revision 2): you are now on Gate · Day (Tue 01 Dec 08:00-16:00); you are off Roof · Look-out (Wed 02 Dec 10:00-14:00)',
    );
  });
}

class _Refusing extends FakeInsightsApi {
  @override
  Future<void> decideSwap(
    String swapId,
    bool approve, {
    String? comment,
  }) async => throw Exception('rules');
}

class _Mine implements MyDutiesApi {
  _Mine(this.duties);

  final List<MyDuty> duties;

  @override
  Future<List<MyDuty>> myDuties(DateTime from, DateTime to) async => duties;
  @override
  Future<List<AppNotification>> notifications() async => [];
  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

extension on BoardSlot {
  BoardSlot copyForPdf(String name) => BoardSlot(
    id: id,
    dutyName: dutyName,
    dutyColor: dutyColor,
    postName: postName,
    shiftName: shiftName,
    date: date,
    unit: unit,
    startsAt: startsAt,
    endsAt: endsAt,
    startLocal: startLocal,
    endLocal: endLocal,
    locked: locked,
    needsReplacement: needsReplacement,
    userId: 'u',
    userName: name,
  );
}
