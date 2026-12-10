import 'package:dutylink/features/groups/group_top_nav.dart';
import 'package:dutylink/features/groups/members_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';

void main() {
  testWidgets('the members screen lists everybody and marks disabled ones', (
    tester,
  ) async {
    final api = FakeGroupsApi()
      ..groups = [makeGroup(isAdmin: true)]
      ..memberList = [
        member('me', 'Alice', isAdmin: true),
        member('u2', 'Bob', rank: 'Sergeant'),
        member('u3', 'Carol'),
      ];
    await pumpScreen(tester, const MembersScreen(groupId: 'g1'), api: api);
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);
    expect(find.text('Sergeant'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Members (3)'), findsOneWidget);
  });

  testWidgets('a manager finds how to add people right on the members screen', (
    tester,
  ) async {
    final api = FakeGroupsApi()
      ..groups = [makeGroup(isAdmin: true)]
      ..memberList = [member('me', 'Alice', isAdmin: true)];
    await pumpScreen(tester, const MembersScreen(groupId: 'g1'), api: api);
    expect(find.byKey(const Key('members-add')), findsOneWidget);
    expect(find.text('Add member'), findsOneWidget);
    // A plain member cannot add people, so there is no button.
    final plain = FakeGroupsApi()
      ..permissions = {}
      ..groups = [makeGroup(isAdmin: false)]
      ..memberList = [member('me', 'Alice')];
    await pumpScreen(tester, const MembersScreen(groupId: 'g1'), api: plain);
    expect(find.byKey(const Key('members-add')), findsNothing);
  });

  testWidgets('the top links bar follows the role', (tester) async {
    final admin = FakeGroupsApi()..groups = [makeGroup(isAdmin: true)];
    await pumpScreen(
      tester,
      Scaffold(
        appBar: AppBar(bottom: const GroupTopNav(groupId: 'g1')),
      ),
      api: admin,
      // Wide enough for every link (on a phone the bar scrolls sideways).
      size: const Size(1400, 1200),
    );
    for (final k in [
      'members',
      'schedule',
      'scheduling',
      'tasks',
      'forms',
      'settings',
    ]) {
      expect(find.byKey(Key('nav-$k')), findsOneWidget, reason: k);
    }

    final plain = FakeGroupsApi()
      ..permissions = <String>{}
      ..groups = [makeGroup(isAdmin: false)];
    await pumpScreen(
      tester,
      Scaffold(
        appBar: AppBar(bottom: const GroupTopNav(groupId: 'g1')),
      ),
      api: plain,
    );
    expect(find.byKey(const Key('nav-members')), findsOneWidget);
    expect(find.byKey(const Key('nav-tasks')), findsOneWidget);
    expect(find.byKey(const Key('nav-scheduling')), findsNothing);
    expect(find.byKey(const Key('nav-settings')), findsNothing);
  });
}
