import 'package:dutylink/features/duties/duties_api.dart';
import 'package:dutylink/features/groups/groups_models.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/schedules/post_assign_screens.dart';
import 'package:dutylink/features/schedules/join_with_code_screen.dart';
import 'package:dutylink/features/schedules/new_schedule_screen.dart';
import 'package:dutylink/features/schedules/schedule_board_screen.dart';
import 'package:dutylink/features/schedules/schedules_api.dart';
import 'package:dutylink/features/schedules/schedules_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'duties_test.dart' show FakeDutiesApi, stationSecurity;
import 'groups_test_helpers.dart';
import 'schedules_test.dart' show cand, slot;
import 'schedules_test_helpers.dart';

BoardSlot withGroup(BoardSlot s, String? groupId, String? groupName) =>
    BoardSlot(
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
      locked: s.locked,
      needsReplacement: s.needsReplacement,
      userId: s.userId,
      userName: s.userName,
      rankTitle: s.rankTitle,
      source: s.source,
      memberGroupId: groupId,
      memberGroupName: groupName,
    );

JointParticipant part(
  String id,
  String name, {
  bool host = false,
  bool ready = false,
  bool shared = false,
  String status = 'JOINED',
  int filled = 0,
}) => JointParticipant(
  groupId: id,
  name: name,
  status: status,
  ready: ready,
  isHost: host,
  shared: shared,
  filled: filled,
);

/// A joint board "City Marathon" hosted by Station A, seen by a scheduler of [mine].
ScheduleBoard jointBoard({
  List<MyGroup> mine = const [MyGroup('gB', 'Station B')],
  String stage = 'COLLECTING',
  String? code,
  List<JointParticipant>? participants,
  String status = 'DRAFT',
  bool approval = false,
}) => ScheduleBoard(
  id: 's1',
  groupId: 'gA',
  name: 'City Marathon',
  status: status,
  kind: 'JOINT',
  periodType: 'WEEKLY',
  startDate: DateTime.utc(2026, 12, 1),
  endDate: DateTime.utc(2026, 12, 2),
  revision: 0,
  timezone: 'Africa/Kigali',
  joint: JointInfo(
    stage: stage,
    hostGroupId: 'gA',
    hostGroupName: 'Station A',
    code: code,
    requireApproval: approval,
    myGroups: mine,
    participants:
        participants ??
        [
          part('gA', 'Station A', host: true, filled: 1),
          part('gB', 'Station B', filled: 1),
        ],
  ),
  slots: [
    withGroup(
      slot('x1', 'Shift 1', '06:00', '14:00', '2026-12-01', user: 'adam'),
      'gA',
      'Station A',
    ),
    withGroup(
      slot(
        'x2',
        'Shift 1',
        '06:00',
        '14:00',
        '2026-12-01',
        unit: 2,
        user: 'beth',
      ),
      'gB',
      'Station B',
    ),
    slot('x3', 'Shift 1', '06:00', '14:00', '2026-12-01', unit: 3),
  ],
);

Future<void> openJoint(
  WidgetTester tester,
  FakeSchedulesApi api, {
  Profile? me,
}) => pumpScreen(
  tester,
  const ScheduleBoardScreen(scheduleId: 's1'),
  api: FakeGroupsApi(),
  overrides: [
    schedulesApiProvider.overrideWithValue(api),
    if (me != null) profileProvider.overrideWith((ref) async => me),
  ],
);

void main() {
  setUpAll(() => boardGridDefault = true);
  group('joint board', () {
    testWidgets('shows the host, the groups with their progress and the stage', (
      tester,
    ) async {
      await openJoint(tester, FakeSchedulesApi(jointBoard()));
      expect(find.text('Hosted by Station A'), findsOneWidget);
      expect(find.text('Groups are filling slots'), findsOneWidget);
      expect(find.byKey(const Key('participant-Station A')), findsOneWidget);
      expect(find.text('Station B · 1 placed'), findsOneWidget);
      // A partner never sees the code.
      expect(find.byKey(const Key('joint-code')), findsNothing);
      // No single-group auto-fill or share, and the group of each person is shown as a badge.
      expect(find.byKey(const Key('auto-fill')), findsNothing);
      expect(find.byKey(const Key('share')), findsNothing);
      expect(find.byKey(const Key('badge-x1')), findsOneWidget);
      expect(find.byKey(const Key('badge-x2')), findsOneWidget);
    });

    testWidgets(
      "other groups' slots are read-only; open slots and my own can be edited",
      (tester) async {
        final api = FakeSchedulesApi(jointBoard())
          ..candidateList = [cand('b2', 'Ben', CandidateState.available)];
        await openJoint(tester, api);
        // Station A's person: only an explanation.
        await tester.tap(find.byKey(const Key('slot-x1')));
        await tester.pumpAndSettle();
        expect(
          find.text('Filled by Station A. Only that group can change it.'),
          findsOneWidget,
        );
        expect(api.calls.where((c) => c.startsWith('candidates')), isEmpty);
        await tester.longPress(find.byKey(const Key('slot-x1')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('menu-remove')), findsNothing);
        // An open slot opens the picker with MY group's people.
        await tester.tap(find.byKey(const Key('slot-x3')));
        await tester.pumpAndSettle();
        expect(api.lastCandidateGroup, 'gB');
        await tester.tap(find.byKey(const Key('candidate-Ben')));
        await tester.pumpAndSettle();
        expect(api.applied.single.single, {
          'op': 'assign',
          'slot': 'x3',
          'user': 'b2',
        });
        // My own person has the long-press menu.
        await tester.longPress(find.byKey(const Key('slot-x2')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('menu-remove')), findsOneWidget);
      },
    );

    testWidgets(
      'a scheduler of two participating groups picks which one they place for',
      (tester) async {
        final api = FakeSchedulesApi(
          jointBoard(
            mine: const [
              MyGroup('gB', 'Station B'),
              MyGroup('gC', 'Station C'),
            ],
          ),
        )..candidateList = [cand('c1', 'Cara', CandidateState.available)];
        await openJoint(tester, api);
        await tester.tap(find.byKey(const Key('joint-group-picker')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Station C').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('slot-x3')));
        await tester.pumpAndSettle();
        expect(api.lastCandidateGroup, 'gC');
      },
    );

    testWidgets(
      'the host sees the code, can copy or renew it and switch approval',
      (tester) async {
        final api = FakeSchedulesApi(
          jointBoard(
            mine: const [MyGroup('gA', 'Station A')],
            code: 'MRT-4827',
          ),
        );
        await openJoint(tester, api);
        expect(
          (tester.widget(find.byKey(const Key('joint-code'))) as SelectableText)
              .data,
          'MRT-4827',
        );
        await tester.tap(find.byKey(const Key('regenerate-code')));
        await tester.pumpAndSettle();
        expect(api.calls, contains('regenerate'));
        await tester.tap(find.byKey(const Key('require-approval')));
        await tester.pumpAndSettle();
        expect(api.calls, contains('options:true'));
      },
    );

    testWidgets(
      'a group waiting to join can be accepted or declined by the host',
      (tester) async {
        final api = FakeSchedulesApi(
          jointBoard(
            mine: const [MyGroup('gA', 'Station A')],
            code: 'MRT-4827',
            participants: [
              part('gA', 'Station A', host: true),
              part('gC', 'Station C', status: 'PENDING'),
            ],
          ),
        );
        await openJoint(tester, api);
        expect(find.text('Station C wants to join'), findsOneWidget);
        await tester.tap(find.byKey(const Key('accept-Station C')));
        await tester.pumpAndSettle();
        expect(api.calls, contains('decide:gC:true'));
      },
    );

    testWidgets('mark my group ready, then the host finalizes', (tester) async {
      final api = FakeSchedulesApi(
        jointBoard(mine: const [MyGroup('gA', 'Station A')], code: 'MRT-4827'),
      );
      await openJoint(tester, api);
      await tester.tap(find.byKey(const Key('ready-Station A')));
      await tester.pumpAndSettle();
      expect(api.calls, contains('ready:gA:true'));
      await tester.tap(find.byKey(const Key('finalize')));
      await tester.pumpAndSettle();
      expect(find.text('Finalize the joint schedule?'), findsOneWidget);
      await tester.tap(find.text('Finalize').last);
      await tester.pumpAndSettle();
      expect(api.calls, contains('finalize'));
    });

    testWidgets('a partner cannot finalize but can leave', (tester) async {
      final api = FakeSchedulesApi(jointBoard());
      await openJoint(tester, api);
      expect(find.byKey(const Key('finalize')), findsNothing);
      expect(find.byKey(const Key('ready-Station B')), findsOneWidget);
      await tester.tap(find.byKey(const Key('leave-Station B')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave').last);
      await tester.pumpAndSettle();
      expect(api.calls, contains('leave:gB'));
    });

    testWidgets(
      'after finalizing each group shares to its own members; the host can still reopen',
      (tester) async {
        final api = FakeSchedulesApi(
          jointBoard(
            mine: const [MyGroup('gA', 'Station A')],
            stage: 'FINALIZED',
            status: 'SHARED',
            participants: [
              part('gA', 'Station A', host: true, ready: true),
              part('gB', 'Station B', ready: true),
            ],
          ),
        );
        await openJoint(tester, api);
        expect(find.text('Finalized'), findsOneWidget);
        expect(find.byKey(const Key('finalize')), findsNothing);
        expect(find.byKey(const Key('ready-Station A')), findsNothing);
        expect(find.byKey(const Key('reopen')), findsOneWidget);
        await tester.tap(find.byKey(const Key('share-Station A')));
        await tester.pumpAndSettle();
        expect(api.calls, contains('shareJoint:gA'));
      },
    );

    testWidgets('no reopening once a group has shared', (tester) async {
      final api = FakeSchedulesApi(
        jointBoard(
          mine: const [MyGroup('gA', 'Station A')],
          stage: 'FINALIZED',
          status: 'SHARED',
          participants: [
            part('gA', 'Station A', host: true, ready: true, shared: true),
            part('gB', 'Station B', ready: true),
          ],
        ),
      );
      await openJoint(tester, api);
      expect(find.byKey(const Key('reopen')), findsNothing);
      expect(find.byKey(const Key('share-Station A')), findsNothing);
    });

    testWidgets(
      'members of a group that shared see everybody with rank and group name',
      (tester) async {
        final board = jointBoard(
          mine: const [],
          stage: 'FINALIZED',
          status: 'SHARED',
          participants: [
            part('gA', 'Station A', host: true, shared: true),
            part('gB', 'Station B', shared: true),
          ],
        );
        final api = FakeSchedulesApi(
          ScheduleBoard(
            id: board.id,
            groupId: board.groupId,
            name: board.name,
            status: board.status,
            kind: 'JOINT',
            periodType: board.periodType,
            startDate: board.startDate,
            endDate: board.endDate,
            revision: 1,
            timezone: board.timezone,
            joint: board.joint,
            slots: [
              BoardSlot(
                id: 'v1',
                dutyName: 'City Marathon',
                dutyColor: '#1B3168',
                postName: 'Main Gate',
                shiftName: 'Shift 1',
                date: DateTime.utc(2026, 12, 1),
                unit: 1,
                startsAt: DateTime.utc(2026, 12, 1, 6),
                endsAt: DateTime.utc(2026, 12, 1, 14),
                startLocal: '06:00',
                endLocal: '14:00',
                locked: false,
                needsReplacement: false,
                userId: 'beth',
                userName: 'Beth',
                rankTitle: 'Sergeant',
                memberGroupId: 'gB',
                memberGroupName: 'Station B',
              ),
            ],
          ),
        );
        await openJoint(
          tester,
          api,
          me: Profile(
            id: 'adam',
            phoneE164: '+250788000001',
            displayName: 'Adam',
          ),
        );
        expect(find.text('Beth · Sergeant · Station B'), findsOneWidget);
        expect(find.byKey(const Key('finalize')), findsNothing);
        expect(find.byKey(const Key('ready-Station A')), findsNothing);
      },
    );
  });

  group('join with a code', () {
    JointPreview preview({bool approval = false, bool already = false}) =>
        JointPreview(
          scheduleId: 's1',
          name: 'City Marathon',
          hostGroup: 'Station A',
          startDate: DateTime.utc(2026, 12, 1),
          endDate: DateTime.utc(2026, 12, 7),
          duties: const ['City Marathon'],
          posts: const ['Main Gate', 'Patrol'],
          groups: const ['Station A'],
          slotCount: 49,
          alreadyJoined: already,
          requireApproval: approval,
        );

    Future<void> open(WidgetTester tester, FakeSchedulesApi api) => pumpScreen(
      tester,
      const JoinWithCodeScreen(groupId: 'gB'),
      api: FakeGroupsApi(),
      overrides: [schedulesApiProvider.overrideWithValue(api)],
    );

    testWidgets('a wrong code says "Code not found"', (tester) async {
      final api = FakeSchedulesApi(jointBoard());
      await open(tester, api);
      await tester.enterText(
        find.byKey(const Key('joint-code-field')),
        'zzz-2222',
      );
      await tester.tap(find.byKey(const Key('look-up-code')));
      await tester.pumpAndSettle();
      expect(api.calls, contains('preview:ZZZ-2222:gB'));
      expect(find.text('Code not found.'), findsOneWidget);
      expect(find.byKey(const Key('joint-preview')), findsNothing);
    });

    testWidgets('a short code is refused before asking the server', (
      tester,
    ) async {
      final api = FakeSchedulesApi(jointBoard());
      await open(tester, api);
      await tester.enterText(find.byKey(const Key('joint-code-field')), 'AB');
      await tester.tap(find.byKey(const Key('look-up-code')));
      await tester.pumpAndSettle();
      expect(find.text('Enter the code.'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets(
      'preview shows what you would join, then join sends the same code for this group',
      (tester) async {
        final api = FakeSchedulesApi(jointBoard())..previewResult = preview();
        await open(tester, api);
        await tester.enterText(
          find.byKey(const Key('joint-code-field')),
          'MRT-4827',
        );
        await tester.tap(find.byKey(const Key('look-up-code')));
        await tester.pumpAndSettle();
        expect(find.text('City Marathon'), findsOneWidget);
        expect(find.text('Hosted by Station A'), findsOneWidget);
        expect(find.text('Posts: Main Gate, Patrol'), findsOneWidget);
        expect(find.text('49 places to fill'), findsOneWidget);
        await tester.tap(find.byKey(const Key('join-joint')));
        await tester.pumpAndSettle();
        expect(api.calls, contains('join:MRT-4827:gB'));
      },
    );

    testWidgets('a host that approves groups says the request was sent', (
      tester,
    ) async {
      final api = FakeSchedulesApi(jointBoard())
        ..previewResult = preview(approval: true)
        ..joinResult = const JoinResult('PENDING', 's1');
      await open(tester, api);
      await tester.enterText(
        find.byKey(const Key('joint-code-field')),
        'MRT-4827',
      );
      await tester.tap(find.byKey(const Key('look-up-code')));
      await tester.pumpAndSettle();
      expect(find.text('The host must approve your group.'), findsOneWidget);
    });

    testWidgets('joining with a code that stopped working shows not found', (
      tester,
    ) async {
      final api = FakeSchedulesApi(jointBoard())
        ..previewResult = preview()
        ..joinResult = const JoinResult('NOT_FOUND', null);
      await open(tester, api);
      await tester.enterText(
        find.byKey(const Key('joint-code-field')),
        'MRT-4827',
      );
      await tester.tap(find.byKey(const Key('look-up-code')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('join-joint')));
      await tester.pumpAndSettle();
      expect(find.text('Code not found.'), findsOneWidget);
      expect(find.byKey(const Key('joint-preview')), findsNothing);
    });
  });

  group('starting a joint schedule', () {
    Future<(FakeSchedulesApi, FakeGroupsApi)> open(
      WidgetTester tester, {
      bool inCommunity = true,
      Set<String>? perms,
    }) async {
      final api = FakeSchedulesApi(jointBoard());
      final groups = FakeGroupsApi()
        ..groups = [
          GroupSummary(
            id: 'g1',
            name: 'Station A',
            timezone: 'Africa/Kigali',
            isAdmin: true,
            memberCount: 3,
            communityId: inCommunity ? 'c1' : null,
            communityName: inCommunity ? 'Kigali Police' : null,
          ),
        ];
      if (perms != null) groups.permissions = perms;
      final duties = FakeDutiesApi()..duties = [stationSecurity()];
      await pumpScreen(
        tester,
        NewScheduleScreen(groupId: 'g1', today: DateTime.utc(2026, 12, 1)),
        api: groups,
        overrides: [
          schedulesApiProvider.overrideWithValue(api),
          dutiesApiProvider.overrideWithValue(duties),
        ],
      );
      return (api, groups);
    }

    testWidgets(
      'a group in a community can share the new schedule with a code',
      (tester) async {
        final (api, _) = await open(tester);
        await tester.tap(find.byKey(const Key('pick-duty-Station Security')));
        await tester.tap(find.byKey(const Key('with-code')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('create-schedule')));
        await tester.tap(find.byKey(const Key('create-schedule')));
        await tester.pumpAndSettle();
        expect(api.calls.where((c) => c.startsWith('create:')), hasLength(1));
        expect(api.calls, contains('enableJoint:s-new'));
      },
    );

    testWidgets('without the switch it is a normal schedule', (tester) async {
      final (api, _) = await open(tester);
      await tester.tap(find.byKey(const Key('pick-duty-Station Security')));
      await tester.ensureVisible(find.byKey(const Key('create-schedule')));
      await tester.tap(find.byKey(const Key('create-schedule')));
      await tester.pumpAndSettle();
      expect(api.calls.any((c) => c.startsWith('enableJoint')), isFalse);
    });

    testWidgets('a standalone group does not get the switch', (tester) async {
      await open(tester, inCommunity: false);
      expect(find.byKey(const Key('with-code')), findsNothing);
    });

    testWidgets('a scheduler without JOINT_SCHEDULE does not get the switch', (
      tester,
    ) async {
      await open(tester, perms: {'SCHEDULE', 'MANAGE_DUTIES'});
      expect(find.byKey(const Key('with-code')), findsNothing);
    });
  });
}
