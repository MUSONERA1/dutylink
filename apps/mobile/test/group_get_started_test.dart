import 'package:dutylink/features/duties/duties_api.dart';
import 'package:dutylink/features/duties/duties_models.dart';
import 'package:dutylink/features/groups/group_get_started.dart';
import 'package:dutylink/features/schedules/schedules_api.dart';
import 'package:dutylink/features/schedules/schedules_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';

ScheduleSummary _shared() => ScheduleSummary(
  id: 's1',
  name: 'Week',
  status: 'SHARED',
  periodType: 'WEEKLY',
  startDate: DateTime.utc(2026, 12, 1),
  endDate: DateTime.utc(2026, 12, 7),
  dutyNames: const ['Security'],
  slotCount: 7,
  filledCount: 7,
);

DutyView _duty() => const DutyView(
  id: 'd1',
  name: 'Security',
  color: '#1B3168',
  enabled: true,
  isJoint: false,
);

void main() {
  Future<void> open(
    WidgetTester tester, {
    required int members,
    List<DutyView> duties = const [],
    List<ScheduleSummary> schedules = const [],
    Set<String>? perms,
  }) {
    final api = FakeGroupsApi()
      ..groups = [makeGroup()]
      ..memberList = [
        for (var i = 0; i < members; i++)
          member('u$i', 'Person $i', isAdmin: i == 0),
      ];
    if (perms != null) api.permissions = perms;
    return pumpScreen(
      tester,
      const Scaffold(body: GroupGetStarted(groupId: 'g1')),
      api: api,
      overrides: [
        dutyTreeProvider('g1').overrideWith((ref) async => duties),
        schedulesProvider('g1').overrideWith((ref) async => schedules),
      ],
    );
  }

  testWidgets('a new group: three steps and the first one to do', (
    tester,
  ) async {
    await open(tester, members: 1);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.byKey(const Key('g-step-people-todo')), findsOneWidget);
    expect(find.byKey(const Key('g-step-duty-todo')), findsOneWidget);
    expect(find.byKey(const Key('g-step-schedule-todo')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('group-get-started-next')),
        matching: find.text('Add people'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('steps tick themselves off and the button moves on', (
    tester,
  ) async {
    await open(tester, members: 3, duties: [_duty()]);
    expect(find.byKey(const Key('g-step-people-done')), findsOneWidget);
    expect(find.byKey(const Key('g-step-duty-done')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('group-get-started-next')),
        matching: find.text('Create schedule'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('it disappears once a schedule is shared', (tester) async {
    await open(tester, members: 3, duties: [_duty()], schedules: [_shared()]);
    expect(find.byKey(const Key('group-get-started')), findsNothing);
  });

  testWidgets('a plain member is not guided to run the group', (tester) async {
    await open(tester, members: 1, perms: <String>{});
    expect(find.byKey(const Key('group-get-started')), findsNothing);
  });
}
