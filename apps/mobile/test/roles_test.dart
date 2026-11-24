import 'package:dutylink/features/groups/group_info_screen.dart';
import 'package:dutylink/features/groups/group_settings_screen.dart';
import 'package:dutylink/features/groups/groups_models.dart';
import 'package:dutylink/features/groups/permissions.dart';
import 'package:dutylink/features/groups/role_editor_screen.dart';
import 'package:dutylink/features/groups/roles_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';

final _me = Profile(id: 'me', phoneE164: '+250788000001', displayName: 'Alice');
Override get _profile => profileProvider.overrideWith((ref) async => _me);

RoleView role(String id, String name, int rank, List<String> perms) => RoleView(
  id: id,
  name: name,
  rank: rank,
  permissions: perms,
  memberCount: 1,
);

void main() {
  group('permissions', () {
    test('GroupPermissions answers from the granted set', () {
      const p = GroupPermissions({'MANAGE_MEMBERS', 'VIEW_STATS'});
      expect(p.can('VIEW_STATS'), isTrue);
      expect(p.canManageMembers, isTrue);
      expect(p.canManageRoles, isFalse);
      expect(p.canManageSettings, isFalse);
    });

    test('every permission has a plain-language label', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      for (final p in GroupPermission.all) {
        final label = permissionLabel(l10n, p);
        expect(label, isNot(p), reason: p);
        expect(label, startsWith('Can '));
      }
      expect(GroupPermission.all, hasLength(9));
    });
  });

  group('roles list', () {
    testWidgets('shows roles by rank with responsibilities and people', (
      tester,
    ) async {
      final api = FakeGroupsApi()
        ..roleList = [
          role('r1', 'Leader 1', 1, ['SCHEDULE', 'VIEW_STATS']),
          role('r2', 'Welfare', 2, ['HANDLE_REQUESTS']),
        ];
      await pumpScreen(tester, const RolesScreen(groupId: 'g1'), api: api);
      expect(find.text('Leader 1'), findsOneWidget);
      expect(find.textContaining('2 responsibilities'), findsOneWidget);
      expect(find.textContaining('1 responsibility'), findsOneWidget);
      expect(find.text('New role'), findsOneWidget);
    });

    testWidgets('a leader without MANAGE_ROLES can look but not edit', (
      tester,
    ) async {
      final api = FakeGroupsApi()
        ..permissions = {'VIEW_STATS'}
        ..roleList = [
          role('r1', 'Leader 1', 1, ['SCHEDULE']),
        ];
      await pumpScreen(tester, const RolesScreen(groupId: 'g1'), api: api);
      expect(find.text('Leader 1'), findsOneWidget);
      expect(find.text('New role'), findsNothing);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
    });

    testWidgets('explains when there are no roles yet', (tester) async {
      await pumpScreen(
        tester,
        const RolesScreen(groupId: 'g1'),
        api: FakeGroupsApi(),
      );
      expect(find.textContaining('No leader roles yet'), findsOneWidget);
    });
  });

  group('role editor', () {
    testWidgets('creates a role from plain-language checkboxes', (
      tester,
    ) async {
      final api = FakeGroupsApi();
      await pumpScreen(tester, const RoleEditorScreen(groupId: 'g1'), api: api);
      await tester.enterText(find.byType(TextField).at(0), 'Leader 1');
      await tester.enterText(find.byType(TextField).at(1), '1');
      await tester.tap(find.text('Can build and share schedules'));
      await tester.tap(find.text('Can see member statistics'));
      await tester.pump();
      await tester.tap(find.text('Save role'));
      await tester.pump();
      expect(api.calls, ['createRole:Leader 1:1:SCHEDULE,VIEW_STATS']);
    });

    testWidgets('validates the name and the rank before calling the server', (
      tester,
    ) async {
      final api = FakeGroupsApi();
      await pumpScreen(tester, const RoleEditorScreen(groupId: 'g1'), api: api);
      await tester.enterText(find.byType(TextField).at(1), '0');
      await tester.tap(find.text('Save role'));
      await tester.pump();
      expect(find.text('Please enter a role name.'), findsOneWidget);
      expect(find.text('Rank must be a number from 1 to 99.'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('edits an existing role and can delete it after confirming', (
      tester,
    ) async {
      final api = FakeGroupsApi()
        ..roleList = [
          role('r1', 'Welfare', 2, ['HANDLE_REQUESTS']),
        ];
      await pumpScreen(
        tester,
        const RoleEditorScreen(groupId: 'g1', roleId: 'r1'),
        api: api,
      );
      expect(find.text('Welfare'), findsOneWidget);
      await tester.tap(find.text('Can see member statistics'));
      await tester.pump();
      await tester.tap(find.text('Save role'));
      await tester.pump();
      expect(api.calls, ['updateRole:r1:Welfare:2:HANDLE_REQUESTS,VIEW_STATS']);

      api.calls.clear();
      await tester.tap(find.text('Delete role'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Welfare?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Delete role').last);
      await tester.pumpAndSettle();
      expect(api.calls, ['deleteRole:r1']);
    });

    testWidgets('a leader cannot tick responsibilities they do not hold', (
      tester,
    ) async {
      final api = FakeGroupsApi()..permissions = {'MANAGE_ROLES', 'VIEW_STATS'};
      await pumpScreen(tester, const RoleEditorScreen(groupId: 'g1'), api: api);
      final schedule = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'Can build and share schedules'),
      );
      final stats = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'Can see member statistics'),
      );
      expect(schedule.onChanged, isNull); // not theirs to give
      expect(stats.onChanged, isNotNull);
    });
  });

  group('group info follows permissions', () {
    FakeGroupsApi api({required Set<String> perms, bool admin = false}) =>
        FakeGroupsApi()
          ..permissions = perms
          ..groups = [makeGroup(isAdmin: admin)]
          ..memberList = [
            member('me', 'Alice', isAdmin: admin),
            member('u2', 'Bob', isAdmin: !admin),
            member(
              'u3',
              'Carol',
              roleId: 'r1',
              roleName: 'Leader 1',
              rank: 'Sergeant',
            ),
          ];

    testWidgets('shows the role and rank next to a member', (tester) async {
      await pumpScreen(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        api: api(perms: {}),
        overrides: [_profile],
      );
      expect(find.text('Leader 1 · Sergeant'), findsOneWidget);
    });

    testWidgets(
      'a leader with only HANDLE_REQUESTS sees no management buttons',
      (tester) async {
        await pumpScreen(
          tester,
          const GroupInfoScreen(groupId: 'g1'),
          api: api(perms: {'HANDLE_REQUESTS'}),
          overrides: [_profile],
        );
        expect(find.text('Invite from contacts'), findsNothing);
        expect(find.text('Invite link / QR code'), findsNothing);
        expect(find.text('Group settings'), findsNothing);
        expect(find.byType(PopupMenuButton<String>), findsNothing);
        expect(find.text('Leaders & roles'), findsOneWidget); // anyone can look
      },
    );

    testWidgets(
      'MANAGE_MEMBERS shows invites, but not settings or role editing',
      (tester) async {
        await pumpScreen(
          tester,
          const GroupInfoScreen(groupId: 'g1'),
          api: api(perms: {'MANAGE_MEMBERS'}),
          overrides: [_profile],
        );
        expect(find.text('Invite from contacts'), findsOneWidget);
        expect(find.text('Group settings'), findsNothing);
        await tester.tap(find.byType(PopupMenuButton<String>).first);
        await tester.pumpAndSettle();
        expect(find.text('Role and rank'), findsOneWidget);
        expect(find.text('Remove from group'), findsOneWidget);
        expect(
          find.text('Make admin'),
          findsNothing,
        ); // only the admin hands over
      },
    );

    testWidgets('MANAGE_GROUP_SETTINGS shows the settings entry', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        api: api(perms: {'MANAGE_GROUP_SETTINGS'}),
        overrides: [_profile],
      );
      expect(find.text('Group settings'), findsOneWidget);
      expect(find.text('Invite from contacts'), findsNothing);
    });

    testWidgets('the admin can assign a role and a rank to a member', (
      tester,
    ) async {
      final fake = api(perms: FakeGroupsApi().permissions, admin: true)
        ..roleList = [
          role('r1', 'Leader 1', 1, ['SCHEDULE']),
        ];
      await pumpScreen(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        api: fake,
        overrides: [_profile],
      );
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Role and rank'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<String?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leader 1 (Rank 1)').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Captain');
      await tester.enterText(find.byType(TextField).at(1), 'Armed, Driver');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(fake.calls, [
        'assignRole:u2:r1',
        'details:u2:Captain:Armed| Driver',
      ]);
    });
  });

  group('group settings', () {
    testWidgets('loads the current rules and saves the changes', (
      tester,
    ) async {
      final api = FakeGroupsApi()
        ..settingsValue = const GroupSettings(
          name: 'Station A',
          timezone: 'Africa/Kigali',
          restHours: 8,
          maxShiftsPerDay: 1,
          maxShiftsPerWeek: 6,
        );
      await pumpScreen(
        tester,
        const GroupSettingsScreen(groupId: 'g1'),
        api: api,
      );
      expect(find.text('Station A'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add_circle_outline).first); // rest +1
      await tester.pump();
      await tester.tap(find.byType(Switch));
      await tester.tap(find.text('Save settings'));
      await tester.pump();

      expect(api.calls, hasLength(1));
      expect(api.calls.single, contains('updateGroup:Station A:Africa/Kigali'));
      expect(api.calls.single, contains('restHours: 9'));
      expect(api.calls.single, contains('adminsOnlyChat: true'));
    });
  });
}
