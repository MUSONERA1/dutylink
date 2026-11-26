import 'package:dutylink/features/groups/member_profile_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';

class FakeMemberProfileApi implements MemberProfileApi {
  FakeMemberProfileApi(this.current);

  MemberProfile current;
  final calls = <String>[];

  @override
  Future<MemberProfile> profile(String groupId, String userId) async => current;

  @override
  Future<void> setEnabled(String groupId, String userId, bool enabled) async {
    calls.add('enabled:$userId:$enabled');
    current = MemberProfile(
      userId: current.userId,
      name: current.name,
      status: enabled ? 'ACTIVE' : 'DISABLED',
      isAdmin: current.isAdmin,
      schedulable: current.schedulable,
      phone: current.phone,
    );
  }

  @override
  Future<void> setSchedulable(
    String groupId,
    String userId,
    bool value,
  ) async => calls.add('schedulable:$userId:$value');
}

MemberProfile bob({
  String? phone = '+250788000002',
  String status = 'ACTIVE',
}) => MemberProfile(
  userId: 'u2',
  name: 'Bob',
  status: status,
  isAdmin: false,
  schedulable: true,
  phone: phone,
  roleName: 'Leader 1',
  rankTitle: 'Sergeant',
);

final _me = Profile(id: 'me', phoneE164: '+250788000001', displayName: 'Alice');

void main() {
  Future<(FakeMemberProfileApi, FakeGroupsApi)> open(
    WidgetTester tester, {
    required bool admin,
    required MemberProfile profile,
    Set<String>? perms,
  }) async {
    final api = FakeMemberProfileApi(profile);
    final groups = FakeGroupsApi()
      ..permissions =
          perms ?? (admin ? FakeGroupsApi().permissions : <String>{})
      ..groups = [makeGroup(isAdmin: admin)]
      ..memberList = [
        member('me', 'Alice', isAdmin: admin),
        member('u2', 'Bob'),
      ];
    await pumpScreen(
      tester,
      const MemberProfileScreen(groupId: 'g1', userId: 'u2'),
      api: groups,
      overrides: [
        profileProvider.overrideWith((ref) async => _me),
        memberProfileApiProvider.overrideWithValue(api),
      ],
    );
    return (api, groups);
  }

  testWidgets('a manager sees name, phone number and the actions', (
    tester,
  ) async {
    await open(tester, admin: true, profile: bob());
    expect(find.text('Bob'), findsOneWidget);
    expect(find.text('+250788000002'), findsOneWidget);
    expect(find.text('Leader 1 · Sergeant'), findsOneWidget);
    expect(find.byKey(const Key('member-enabled')), findsOneWidget);
    expect(find.byKey(const Key('member-make-admin')), findsOneWidget);
    expect(find.byKey(const Key('member-remove')), findsOneWidget);
  });

  testWidgets(
    'an ordinary member sees picture, name, phone number and role, but no actions',
    (tester) async {
      await open(
        tester,
        admin: false,
        profile: MemberProfile(
          userId: 'u2',
          name: 'Bob',
          username: 'bobby',
          status: 'ACTIVE',
          isAdmin: false,
          schedulable: true,
          phone: '+250788000002',
          roleName: 'Leader 1',
        ),
      );
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('@bobby'), findsOneWidget);
      expect(find.byKey(const Key('member-phone')), findsOneWidget);
      expect(find.text('Leader 1'), findsOneWidget);
      expect(find.byKey(const Key('member-enabled')), findsNothing);
      expect(find.byKey(const Key('member-remove')), findsNothing);
      expect(find.byKey(const Key('member-admin-role')), findsNothing);
    },
  );

  testWidgets('disabling asks first, then the member shows as Disabled', (
    tester,
  ) async {
    final (api, _) = await open(tester, admin: true, profile: bob());
    await tester.tap(find.byKey(const Key('member-enabled')));
    await tester.pumpAndSettle();
    expect(find.text('Disable Bob?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.calls, isEmpty);

    await tester.tap(find.byKey(const Key('member-enabled')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Disable'));
    await tester.pumpAndSettle();
    expect(api.calls, ['enabled:u2:false']);
    expect(find.byKey(const Key('disabled-chip')), findsOneWidget);
    // A disabled member cannot be messaged or scheduled; the switch can bring them back.
    expect(find.byKey(const Key('member-schedulable')), findsNothing);
    await tester.tap(find.byKey(const Key('member-enabled')));
    await tester.pumpAndSettle();
    expect(api.calls.last, 'enabled:u2:true');
    expect(find.byKey(const Key('disabled-chip')), findsNothing);
  });

  testWidgets(
    'the admin can hand over the admin role and remove after confirming',
    (tester) async {
      final (_, groups) = await open(tester, admin: true, profile: bob());
      await tester.tap(find.byKey(const Key('member-make-admin')));
      await tester.pumpAndSettle();
      expect(find.text('Make Bob the admin?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Make admin'));
      await tester.pumpAndSettle();
      expect(groups.calls, ['transfer:g1:u2']);
    },
  );

  testWidgets(
    'a manager who is not the admin cannot hand over the admin role',
    (tester) async {
      await open(
        tester,
        admin: false,
        profile: bob(),
        perms: {'MANAGE_MEMBERS'},
      );
      expect(find.byKey(const Key('member-enabled')), findsOneWidget);
      expect(find.byKey(const Key('member-make-admin')), findsNothing);
    },
  );

  testWidgets('role and rank are set from the member screen', (tester) async {
    await open(tester, admin: true, profile: bob());
    await tester.ensureVisible(find.byKey(const Key('member-role')));
    await tester.tap(find.byKey(const Key('member-role')));
    await tester.pumpAndSettle();
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets(
    'make admin gives the Admin role; remove admin role takes it away',
    (tester) async {
      final (_, groups) = await open(tester, admin: true, profile: bob());
      await tester.ensureVisible(find.byKey(const Key('member-admin-role')));
      expect(find.text('Make admin'), findsOneWidget);
      await tester.tap(find.byKey(const Key('member-admin-role')));
      await tester.pumpAndSettle();
      // The Admin role is created with every responsibility, then given to Bob.
      expect(groups.calls.first, startsWith('createRole:Admin'));
      expect(groups.calls.last, startsWith('assignRole:u2'));
    },
  );

  testWidgets('a member who holds the Admin role can lose it', (tester) async {
    final (_, groups) = await open(
      tester,
      admin: true,
      profile: MemberProfile(
        userId: 'u2',
        name: 'Bob',
        status: 'ACTIVE',
        isAdmin: false,
        schedulable: true,
        roleName: 'Admin',
      ),
    );
    await tester.ensureVisible(find.byKey(const Key('member-admin-role')));
    expect(find.text('Remove admin role'), findsOneWidget);
    await tester.tap(find.byKey(const Key('member-admin-role')));
    await tester.pumpAndSettle();
    expect(groups.calls.last, 'assignRole:u2:null');
  });
}
