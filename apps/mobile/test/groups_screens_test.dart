import 'package:dutylink/features/contacts/contacts_service.dart';
import 'package:dutylink/features/groups/group_info_screen.dart';
import 'package:dutylink/features/groups/groups_list_screen.dart';
import 'package:dutylink/features/groups/groups_models.dart';
import 'package:dutylink/features/groups/invitations_screen.dart';
import 'package:dutylink/features/groups/invite_contacts_screen.dart';
import 'package:dutylink/features/groups/invite_link_screen.dart';
import 'package:dutylink/features/groups/join_requests_screen.dart';
import 'package:dutylink/features/groups/join_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'groups_test_helpers.dart';

final _me = Profile(id: 'me', phoneE164: '+250788000001', displayName: 'Alice');

Override get _profile => profileProvider.overrideWith((ref) async => _me);

void main() {
  group('invite links', () {
    test('parseInviteToken reads a pasted link or a bare token', () {
      const token = 'jlabcdef0123456789abcdef0123456789';
      expect(parseInviteToken('dutylink:///join/$token'), token);
      expect(parseInviteToken('  dutylink://join/$token  '), token);
      expect(parseInviteToken(token), token);
      expect(parseInviteToken(''), isNull);
      expect(parseInviteToken('hello world'), isNull);
      expect(parseInviteToken('dutylink:///join/short'), isNull);
    });

    test('inviteLinkFor round-trips through parseInviteToken', () {
      const token = 'jlabcdef0123456789abcdef0123456789';
      expect(parseInviteToken(inviteLinkFor(token)), token);
    });
  });

  group('groups list', () {
    testWidgets('explains what to do when there are no groups', (tester) async {
      await pumpScreen(tester, const GroupsListScreen(), api: FakeGroupsApi());
      expect(find.textContaining('not in any group yet'), findsOneWidget);
      expect(find.text('New group'), findsOneWidget);
    });

    testWidgets('lists my groups with the admin label and member count', (
      tester,
    ) async {
      final api = FakeGroupsApi()
        ..groups = [
          makeGroup(name: 'Station A', isAdmin: true, memberCount: 3),
          makeGroup(
            id: 'g2',
            name: 'Night Patrol',
            isAdmin: false,
            memberCount: 1,
          ),
        ];
      await pumpScreen(tester, const GroupsListScreen(), api: api);
      expect(find.text('Station A'), findsOneWidget);
      expect(find.text('Night Patrol'), findsOneWidget);
      expect(find.text('3 members'), findsOneWidget);
      expect(find.text('1 member'), findsOneWidget);
      expect(
        find.text('Admin'),
        findsOneWidget,
      ); // only for the group I administer
    });

    testWidgets('shows a badge with the number of pending invitations', (
      tester,
    ) async {
      final api = FakeGroupsApi()
        ..invitations = [
          InvitationView(
            id: 'i1',
            groupId: 'g9',
            groupName: 'Other',
            invitedByName: 'Bob',
            expiresAt: DateTime.now().add(const Duration(days: 3)),
          ),
        ];
      await pumpScreen(tester, const GroupsListScreen(), api: api);
      expect(find.text('1'), findsOneWidget);
    });
  });

  group('invitations inbox', () {
    InvitationView inv() => InvitationView(
      id: 'i1',
      groupId: 'g9',
      groupName: 'Station B',
      invitedByName: 'Bob',
      expiresAt: DateTime.now().add(const Duration(days: 10)),
    );

    testWidgets('shows who invited me and lets me accept', (tester) async {
      final api = FakeGroupsApi()..invitations = [inv()];
      await pumpScreen(tester, const InvitationsScreen(), api: api);
      expect(find.text('Station B'), findsOneWidget);
      expect(find.text('Bob invited you'), findsOneWidget);
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();
      expect(api.calls, ['respond:i1:true']);
    });

    testWidgets('lets me decline', (tester) async {
      final api = FakeGroupsApi()..invitations = [inv()];
      await pumpScreen(tester, const InvitationsScreen(), api: api);
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(api.calls, ['respond:i1:false']);
    });

    testWidgets('says so when there is nothing pending', (tester) async {
      await pumpScreen(tester, const InvitationsScreen(), api: FakeGroupsApi());
      expect(find.text('You have no pending invitations.'), findsOneWidget);
    });

    testWidgets('shows the server message when the answer fails', (
      tester,
    ) async {
      final api = FakeGroupsApi()
        ..invitations = [inv()]
        ..failWith = const PostgrestException(
          message: 'invitation expired',
          code: 'P0001',
        );
      await pumpScreen(tester, const InvitationsScreen(), api: api);
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();
      expect(find.text('invitation expired'), findsOneWidget);
    });
  });

  group('group info', () {
    FakeGroupsApi apiFor({required bool isAdmin}) => FakeGroupsApi()
      ..permissions = isAdmin ? FakeGroupsApi().permissions : <String>{}
      ..groups = [makeGroup(isAdmin: isAdmin)]
      ..memberList = [
        member('me', 'Alice', isAdmin: isAdmin),
        member('u2', 'Bob', isAdmin: !isAdmin, rank: 'Sergeant'),
        member('u3', 'Carol'),
      ];

    testWidgets('shows members with the Admin label and ranks', (tester) async {
      await pumpScreen(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        api: apiFor(isAdmin: true),
        overrides: [_profile],
      );
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('Sergeant'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
    });

    testWidgets('the admin sees the invite and request actions', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        api: apiFor(isAdmin: true),
        overrides: [_profile],
      );
      expect(find.text('Add member'), findsOneWidget);
      expect(find.text('Invite link / QR code'), findsOneWidget);
      expect(find.text('Join requests'), findsOneWidget);
    });

    testWidgets('a plain member does not see admin actions', (tester) async {
      await pumpScreen(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        api: apiFor(isAdmin: false),
        overrides: [_profile],
      );
      expect(find.text('Add member'), findsNothing);
      expect(find.text('Invite link / QR code'), findsNothing);
      expect(find.text('Join requests'), findsNothing);
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(find.text('Leave group'), findsOneWidget);
    });

    testWidgets(
      'the admin deletes the group after confirming; others can only leave',
      (tester) async {
        final api = apiFor(isAdmin: true);
        await pumpScreen(
          tester,
          const GroupInfoScreen(groupId: 'g1'),
          api: api,
          overrides: [_profile],
        );
        await tester.scrollUntilVisible(find.text('Delete group'), 200);
        expect(find.text('Leave group'), findsNothing);
        await tester.tap(find.text('Delete group'));
        await tester.pumpAndSettle();
        expect(find.textContaining('cannot be undone'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(api.calls, isEmpty);
      },
    );

    testWidgets('the admin can remove a member after confirming', (
      tester,
    ) async {
      final api = apiFor(isAdmin: true);
      await pumpScreen(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        api: api,
        overrides: [_profile],
      );
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from group'));
      await tester.pumpAndSettle();
      expect(find.text('Remove Bob?'), findsOneWidget);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(api.calls, ['remove:g1:u2']);
    });

    testWidgets('the admin can hand over the admin role after confirming', (
      tester,
    ) async {
      final api = apiFor(isAdmin: true);
      await pumpScreen(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        api: api,
        overrides: [_profile],
      );
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Make admin'));
      await tester.pumpAndSettle();
      expect(find.text('Make Bob the admin?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Make admin'));
      await tester.pumpAndSettle();
      expect(api.calls, ['transfer:g1:u2']);
    });

    testWidgets('someone who is no longer a member sees nothing (V-1)', (
      tester,
    ) async {
      final api = FakeGroupsApi()..groups = [];
      await pumpScreen(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        api: api,
        overrides: [_profile],
      );
      expect(
        find.text('You do not have permission to do that.'),
        findsOneWidget,
      );
      expect(find.text('Bob'), findsNothing);
    });
  });

  group('invite from contacts', () {
    List<ContactMatch> contacts() => const [
      ContactMatch(id: 'u2', displayName: 'Bob'),
      ContactMatch(id: 'u3', displayName: 'Carol'),
      ContactMatch(id: 'u4', displayName: 'Dave'),
    ];

    testWidgets(
      'hides people who are already members and invites the selected',
      (tester) async {
        final api = FakeGroupsApi()..memberList = [member('u2', 'Bob')];
        await pumpScreen(
          tester,
          const InviteContactsScreen(groupId: 'g1'),
          api: api,
          overrides: [
            contactsOnDutyLinkProvider.overrideWith((ref) async => contacts()),
          ],
        );
        expect(find.text('Bob'), findsNothing); // already a member
        expect(find.text('Carol'), findsOneWidget);

        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        await tester.tap(find.text('Carol'));
        await tester.tap(find.text('Dave'));
        await tester.pump();
        await tester.tap(find.text('Invite (2)'));
        await tester.pump();
        expect(api.calls, ['invite:g1:u3,u4']);
      },
    );

    testWidgets('explains when nobody can be invited', (tester) async {
      await pumpScreen(
        tester,
        const InviteContactsScreen(groupId: 'g1'),
        api: FakeGroupsApi(),
        overrides: [contactsOnDutyLinkProvider.overrideWith((ref) async => [])],
      );
      expect(find.textContaining('can be invited right now'), findsOneWidget);
    });
  });

  group('invite link', () {
    testWidgets('can create a link when there is none', (tester) async {
      final api = FakeGroupsApi();
      await pumpScreen(tester, const InviteLinkScreen(groupId: 'g1'), api: api);
      expect(find.text('There is no active link.'), findsOneWidget);
      await tester.tap(find.text('Create link'));
      await tester.pumpAndSettle();
      expect(api.calls, ['createLink:g1']);
      expect(
        find.textContaining('dutylink:///join/jlNEWTOKEN'),
        findsOneWidget,
      );
    });

    testWidgets('shows the active link, and can revoke it', (tester) async {
      final api = FakeGroupsApi()..link = 'jlEXISTING0123456789abcdef';
      await pumpScreen(tester, const InviteLinkScreen(groupId: 'g1'), api: api);
      expect(
        find.text('dutylink:///join/jlEXISTING0123456789abcdef'),
        findsOneWidget,
      );
      await tester.tap(find.text('Revoke link'));
      await tester.pumpAndSettle();
      expect(api.calls, ['revokeLink:g1']);
      expect(find.text('There is no active link.'), findsOneWidget);
    });
  });

  group('join requests', () {
    testWidgets('lets the admin approve or reject', (tester) async {
      final api = FakeGroupsApi()
        ..requests = [
          JoinRequestView(
            id: 'r1',
            userId: 'u9',
            displayName: 'Erin',
            createdAt: DateTime(2026, 11, 24),
          ),
        ];
      await pumpScreen(
        tester,
        const JoinRequestsScreen(groupId: 'g1'),
        api: api,
      );
      expect(find.text('Erin'), findsOneWidget);
      await tester.tap(find.byTooltip('Approve'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Reject'));
      await tester.pumpAndSettle();
      expect(api.calls, ['decide:r1:true', 'decide:r1:false']);
    });

    testWidgets('says so when there are none', (tester) async {
      await pumpScreen(
        tester,
        const JoinRequestsScreen(groupId: 'g1'),
        api: FakeGroupsApi(),
      );
      expect(find.text('No pending requests.'), findsOneWidget);
    });
  });

  group('join with a link', () {
    testWidgets('rejects text that is not an invite link', (tester) async {
      final api = FakeGroupsApi();
      await pumpScreen(tester, const JoinScreen(), api: api);
      await tester.enterText(find.byType(TextField), 'nonsense');
      await tester.tap(find.text('Send request'));
      await tester.pump();
      expect(find.text('That link is not valid.'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('prefills the link opened from a QR code', (tester) async {
      await pumpScreen(
        tester,
        const JoinScreen(initialToken: 'jlabcdef0123456789abcdef0123456789'),
        api: FakeGroupsApi(),
      );
      expect(
        find.text('dutylink:///join/jlabcdef0123456789abcdef0123456789'),
        findsOneWidget,
      );
    });

    testWidgets('shows the server message for a revoked or unknown link', (
      tester,
    ) async {
      final api = FakeGroupsApi()
        ..failWith = const PostgrestException(
          message: 'invalid or expired link',
          code: 'P0001',
        );
      await pumpScreen(tester, const JoinScreen(), api: api);
      await tester.enterText(
        find.byType(TextField),
        'dutylink:///join/jlabcdef0123456789abcdef0123456789',
      );
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      expect(find.text('invalid or expired link'), findsOneWidget);
    });
  });
}
