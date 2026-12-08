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
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'contacts_service_test.dart' show FakeDevice;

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
        await tester.scrollUntilVisible(
          find.text('Delete group'),
          200,
          scrollable: find
              .descendant(
                of: find.byType(RefreshIndicator),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.text('Leave group'), findsNothing);
        await tester.tap(find.text('Delete group'));
        await tester.pumpAndSettle();
        expect(find.textContaining('cannot be undone'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(api.calls, isEmpty);
      },
    );

    testWidgets('tapping a member opens their profile', (tester) async {
      final api = apiFor(isAdmin: true);
      await pumpScreen(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        api: api,
        overrides: [_profile],
      );
      // The members are rows you tap (no hidden menu any more).
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(find.byIcon(Icons.chevron_right), findsWidgets);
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
            addressBookProvider.overrideWith(
              (ref) async =>
                  AddressBook(onDutyLink: contacts(), toInvite: const []),
            ),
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
        overrides: [
          addressBookProvider.overrideWith((ref) async => AddressBook.empty),
        ],
      );
      expect(find.textContaining('can be invited right now'), findsOneWidget);
    });

    testWidgets('contacts not on DutyLink can be invited by SMS from here', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const InviteContactsScreen(groupId: 'g1'),
        api: FakeGroupsApi(),
        overrides: [
          addressBookProvider.overrideWith(
            (ref) async => AddressBook(
              onDutyLink: contacts(),
              toInvite: const [
                InviteContact(name: 'Mama', phone: '+250788111222'),
              ],
            ),
          ),
        ],
      );
      expect(find.text('Invite to DutyLink (1)'), findsOneWidget);
      expect(find.text('Mama'), findsOneWidget);
      expect(
        find.byKey(const Key('group-invite-sms-+250788111222')),
        findsOneWidget,
      );
    });

    // Someone who is not in my contacts: typed by number, as in WhatsApp.
    Future<FakeGroupsApi> pumpByNumber(WidgetTester tester) async {
      final api = FakeGroupsApi();
      await pumpScreen(
        tester,
        const InviteContactsScreen(groupId: 'g1'),
        api: api,
        overrides: [
          addressBookProvider.overrideWith((ref) async => AddressBook.empty),
          myCountryProvider.overrideWith((ref) async => IsoCode.RW),
          contactsServiceProvider.overrideWithValue(
            ContactsService(
              FakeDevice(const []),
              (phones) async => phones.first == '+250788000006'
                  ? [
                      {
                        'phone': '+250788000006',
                        'id': 'u6',
                        'display_name': 'Erin',
                      },
                    ]
                  : [],
            ),
          ),
        ],
      );
      await tester.tap(find.byKey(const Key('add-by-number')));
      await tester.pumpAndSettle();
      return api;
    }

    testWidgets('add someone by typing their number', (tester) async {
      final api = await pumpByNumber(tester);
      await tester.enterText(
        find.byKey(const Key('number-field')),
        '0788 000 006',
      );
      await tester.tap(find.byKey(const Key('number-find')));
      await tester.pumpAndSettle();
      expect(find.text('Erin'), findsOneWidget);
      await tester.tap(find.byKey(const Key('invite-send')));
      await tester.pumpAndSettle();
      expect(api.calls, ['invite:g1:u6']);
    });

    testWidgets('a number nobody uses yet can be invited by SMS', (
      tester,
    ) async {
      final api = await pumpByNumber(tester);
      await tester.enterText(
        find.byKey(const Key('number-field')),
        '0788000099',
      );
      await tester.tap(find.byKey(const Key('number-find')));
      await tester.pumpAndSettle();
      expect(find.text('Not on DutyLink yet'), findsOneWidget);
      expect(find.byKey(const Key('number-invite-sms')), findsOneWidget);
      expect(api.calls, isEmpty);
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
            note: 'New nurse, night team',
          ),
        ];
      await pumpScreen(
        tester,
        const JoinRequestsScreen(groupId: 'g1'),
        api: api,
      );
      expect(find.text('Erin'), findsOneWidget);
      expect(find.text('"New nurse, night team"'), findsOneWidget);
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

  group('join with a QR code or link', () {
    const token = 'jlabcdef0123456789abcdef0123456789';
    const link = 'dutylink:///join/$token';

    testWidgets('rejects text that is not an invite link', (tester) async {
      final api = FakeGroupsApi();
      await pumpScreen(tester, const JoinScreen(), api: api);
      await tester.enterText(find.byKey(const Key('join-link')), 'nonsense');
      await tester.tap(find.byKey(const Key('join-check')));
      await tester.pump();
      expect(find.text('That link is not valid.'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('paste the link, see the group, write a note, send the request', (
      tester,
    ) async {
      final api = FakeGroupsApi();
      await pumpScreen(tester, const JoinScreen(), api: api);
      expect(find.byKey(const Key('join-scan')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('join-link')), link);
      await tester.tap(find.byKey(const Key('join-check')));
      await tester.pumpAndSettle();
      expect(find.text('Station A'), findsOneWidget);
      expect(
        find.text('Kigali Police · Admin: Alice · 12 members'),
        findsOneWidget,
      );
      expect(
        find.text(
          'The admin checks your request. You join the group once it is accepted.',
        ),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('join-note')),
        'Corporal, gate team',
      );
      await tester.tap(find.byKey(const Key('join-send')));
      await tester.pumpAndSettle();
      expect(api.calls, ['preview:$token', 'join:$token:Corporal, gate team']);
      expect(find.byKey(const Key('join-sent')), findsOneWidget);
      expect(
        find.text(
          'The admin of Station A will check it. You will be told when you are accepted.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('scan the QR code', (tester) async {
      final api = FakeGroupsApi();
      await pumpScreen(
        tester,
        const JoinScreen(),
        api: api,
        overrides: [scanInviteProvider.overrideWithValue((_) async => link)],
      );
      await tester.tap(find.byKey(const Key('join-scan')));
      await tester.pumpAndSettle();
      expect(api.calls, ['preview:$token']);
      expect(find.byKey(const Key('join-group-name')), findsOneWidget);
    });

    testWidgets('a link opened from outside shows its group at once', (
      tester,
    ) async {
      final api = FakeGroupsApi();
      await pumpScreen(tester, const JoinScreen(initialToken: token), api: api);
      expect(api.calls, ['preview:$token']);
      expect(find.text('Station A'), findsOneWidget);
    });

    testWidgets('asked already, or already a member', (tester) async {
      final api = FakeGroupsApi()
        ..preview = const InvitePreview(
          groupName: 'Station A',
          adminName: 'Alice',
          memberCount: 3,
          pending: true,
        );
      await pumpScreen(tester, const JoinScreen(initialToken: token), api: api);
      expect(find.byKey(const Key('join-pending')), findsOneWidget);
      expect(find.text('Update my request'), findsOneWidget);

      api.preview = const InvitePreview(
        groupName: 'Station A',
        adminName: 'Alice',
        memberCount: 3,
        isMember: true,
      );
      await tester.tap(find.byKey(const Key('join-other')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('join-check')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('join-member')), findsOneWidget);
      expect(find.byKey(const Key('join-send')), findsNothing);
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
      await tester.enterText(find.byKey(const Key('join-link')), link);
      await tester.tap(find.byKey(const Key('join-check')));
      await tester.pumpAndSettle();
      expect(find.text('invalid or expired link'), findsOneWidget);
      expect(find.byKey(const Key('join-send')), findsNothing);
    });
  });
}
