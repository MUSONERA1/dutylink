import 'package:dutylink/features/chat/group_actions.dart';
import 'package:dutylink/features/groups/permissions.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const everything = {
    GroupPermission.manageMembers,
    GroupPermission.manageRoles,
    GroupPermission.manageDuties,
    GroupPermission.schedule,
    GroupPermission.manageTasks,
    GroupPermission.handleRequests,
    GroupPermission.viewStats,
    GroupPermission.jointSchedule,
    GroupPermission.manageGroupSettings,
  };

  List<GroupMenuEntry> entries(
    Set<String> granted, {
    bool community = false,
    bool confirms = false,
    bool admin = false,
  }) => groupMenuEntries(
    l10n,
    groupId: 'g1',
    can: granted.contains,
    inCommunity: community,
    myId: 'me',
    confirmsRequests: confirms,
    isAdmin: admin,
  );

  Set<String> keys(List<GroupMenuEntry> e) => {
    for (final x in e)
      if (!x.isSection) x.key,
  };

  group('the group menu: every action has one home', () {
    test('what is in the links bar is not repeated in the menu', () {
      final e = entries(everything, community: true);
      final paths = {
        for (final x in e)
          if (!x.isSection) x.path!,
      };
      for (final inBar in [
        '/groups/g1/members',
        '/groups/g1/schedules',
        '/groups/g1/schedules/new',
        '/groups/g1/tasks',
        '/groups/g1/settings',
      ]) {
        expect(paths, isNot(contains(inBar)), reason: inBar);
      }
    });

    test('no action appears twice', () {
      final e = entries(everything, community: true);
      final real = e.where((x) => !x.isSection).toList();
      expect(real.map((x) => x.key).toSet().length, real.length);
      expect(real.map((x) => x.path).toSet().length, real.length);
      expect(real.map((x) => x.label).toSet().length, real.length);
    });

    test('an admin finds everything else, in clear sections', () {
      final e = entries(everything, community: true, admin: true);
      expect(
        keys(e),
        containsAll([
          'menu-info',
          'menu-add-member',
          'menu-invite-link',
          'menu-requests',
          'menu-announcements',
          'menu-duties',
          'menu-swaps',
          'menu-tables',
          'menu-handle-requests',
          'menu-stats',
          'menu-join-code',
          'menu-status',
          'menu-my-stats',
          'menu-new-group',
        ]),
      );
      expect(e.where((x) => x.isSection).map((x) => x.label).toList(), [
        'People',
        'Work',
        'Me',
      ]);
    });

    test('a plain member sees only what is theirs', () {
      expect(keys(entries({})), {
        'menu-info',
        'menu-announcements',
        'menu-swaps',
        'menu-tables',
        'menu-status',
        'menu-my-stats',
        'menu-new-group',
      });
    });

    test('each responsibility opens exactly its own actions', () {
      expect(
        keys(entries({GroupPermission.manageMembers})),
        containsAll(['menu-add-member', 'menu-invite-link', 'menu-requests']),
      );
      expect(
        keys(entries({GroupPermission.manageMembers})),
        isNot(contains('menu-duties')),
      );
      expect(
        keys(entries({GroupPermission.handleRequests})),
        contains('menu-handle-requests'),
      );
      expect(
        keys(entries({GroupPermission.viewStats})),
        contains('menu-stats'),
      );
      expect(
        keys(entries({GroupPermission.manageDuties})),
        contains('menu-duties'),
      );
    });

    test(
      'in a community group only the admin shows the QR code and accepts',
      () {
        const manager = {GroupPermission.manageMembers};
        expect(
          keys(entries(manager, community: true)),
          containsAll(['menu-add-member']),
        );
        expect(
          keys(entries(manager, community: true)),
          isNot(contains('menu-invite-link')),
        );
        expect(
          keys(entries(manager, community: true)),
          isNot(contains('menu-requests')),
        );
        expect(
          keys(entries(manager, community: true, admin: true)),
          containsAll(['menu-invite-link', 'menu-requests']),
        );
        // Outside a community, the leaders who manage members may too.
        expect(
          keys(entries(manager)),
          containsAll(['menu-invite-link', 'menu-requests']),
        );
      },
    );

    test('a member chosen to confirm a kind of request finds the inbox', () {
      expect(keys(entries({})), isNot(contains('menu-handle-requests')));
      expect(
        keys(entries({}, confirms: true)),
        contains('menu-handle-requests'),
      );
    });

    test('joining a joint schedule with a code only exists in a community', () {
      expect(
        keys(entries({GroupPermission.jointSchedule})),
        isNot(contains('menu-join-code')),
      );
      expect(
        keys(entries({GroupPermission.jointSchedule}, community: true)),
        contains('menu-join-code'),
      );
    });

    test('the badges are on the two inboxes only', () {
      final e = entries(everything, community: true, admin: true);
      expect(
        {
          for (final x in e)
            if (x.badge != null) x.key: x.badge,
        },
        {'menu-requests': 'join', 'menu-handle-requests': 'requests'},
      );
    });

    test('the names say what the action does', () {
      final e = entries(everything, community: true, admin: true);
      final labels = {
        for (final x in e)
          if (!x.isSection) x.key: x.label,
      };
      expect(labels['menu-add-member'], 'Add people');
      expect(labels['menu-requests'], 'People asking to join');
      expect(labels['menu-handle-requests'], 'Requests to confirm');
      expect(labels['menu-tables'], 'Tables');
      expect(labels['menu-status'], 'My availability (sick or break)');
      expect(labels['menu-duties'], 'Duties, posts and shifts');
    });
  });
}
