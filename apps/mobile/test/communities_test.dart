import 'package:dutylink/features/chat/chat_api.dart';
import 'package:dutylink/features/communities/add_community_group_screen.dart';
import 'package:dutylink/features/communities/communities_api.dart';
import 'package:dutylink/features/groups/groups_api.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:dutylink/features/communities/communities_list_screen.dart';
import 'package:dutylink/features/communities/communities_models.dart';
import 'package:dutylink/features/communities/community_schedules_screen.dart';
import 'package:dutylink/features/communities/community_settings_screen.dart';
import 'package:dutylink/features/communities/community_admins_screen.dart';
import 'package:dutylink/features/communities/community_groups_screen.dart';
import 'package:dutylink/features/communities/community_home_screen.dart';
import 'package:dutylink/features/communities/community_links_screen.dart';
import 'package:dutylink/features/communities/create_community_screen.dart';
import 'package:dutylink/features/communities/directory_screen.dart';
import 'package:dutylink/features/communities/join_community_screen.dart';
import 'package:dutylink/features/groups/group_info_screen.dart';
import 'package:dutylink/features/groups/groups_models.dart';
import 'package:dutylink/features/groups/invitations_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'communities_test_helpers.dart';
import 'groups_test_helpers.dart';

final _me = Profile(id: 'me', phoneE164: '+250788000001', displayName: 'Alice');
Override get _profile => profileProvider.overrideWith((ref) async => _me);

CommunityGroupView cg(
  String id,
  String name, {
  bool isMember = true,
  String admin = 'Bob',
  int members = 3,
}) => CommunityGroupView(
  id: id,
  name: name,
  memberCount: members,
  adminName: admin,
  isMember: isMember,
);

DirectoryEntry person(
  String id,
  String name, {
  String? rank,
  List<String> groups = const [],
  bool admin = false,
}) => DirectoryEntry(
  userId: id,
  displayName: name,
  rankTitle: rank,
  groupNames: groups,
  isCommunityAdmin: admin,
);

class _GroupChatOnly implements ChatApi {
  @override
  Future<String> groupConversation(String groupId) async => 'conv-$groupId';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('communities tab', () {
    testWidgets('invites you to create a community when you have none', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const CommunitiesListScreen(),
        api: FakeGroupsApi(),
      );
      expect(find.textContaining('not part of any community'), findsOneWidget);
      expect(find.text('New community'), findsOneWidget);
    });

    testWidgets('lists my communities with counts and the admin label', (
      tester,
    ) async {
      final c = FakeCommunitiesApi()
        ..communities = [
          makeCommunity(),
          makeCommunity(id: 'c2', name: 'Other Org', isAdmin: false),
        ];
      await pumpScreen(
        tester,
        const CommunitiesListScreen(),
        api: FakeGroupsApi(),
        communities: c,
      );
      expect(find.text('Kigali Police'), findsOneWidget);
      expect(find.text('Other Org'), findsOneWidget);
      expect(find.textContaining('2 groups · 5 people'), findsNWidgets(2));
      expect(find.text('Admin'), findsOneWidget);
    });
  });

  group('create community', () {
    testWidgets('needs a name', (tester) async {
      final c = FakeCommunitiesApi();
      await pumpScreen(
        tester,
        const CreateCommunityScreen(),
        api: FakeGroupsApi(),
        communities: c,
      );
      await tester.tap(find.text('Create community'));
      await tester.pump();
      expect(find.text('Please enter a community name.'), findsOneWidget);
      expect(c.calls, isEmpty);
    });
  });

  group('community home', () {
    Future<void> open(
      WidgetTester tester,
      CommunitySummary community, {
      FakeCommunitiesApi? api,
    }) {
      final c = (api ?? FakeCommunitiesApi())..communityValue = community;
      return pumpScreen(
        tester,
        const CommunityHomeScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
      );
    }

    testWidgets('the community admin sees every admin tool', (tester) async {
      await open(tester, makeCommunity());
      expect(find.text('Groups'), findsOneWidget);
      expect(find.text('Directory'), findsOneWidget);
      for (final label in ['Add a group', 'Link an existing group']) {
        expect(
          find.text(label, skipOffstage: false),
          findsWidgets,
          reason: label,
        );
      }
      await tester.drag(
        find.byKey(const Key('community-nav-scrollbar')),
        const Offset(-600, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Community admins'), findsOneWidget);
      expect(find.text('Community settings'), findsOneWidget);
    });

    testWidgets('a plain community member only sees groups and the directory', (
      tester,
    ) async {
      await open(tester, makeCommunity(isAdmin: false));
      expect(find.text('Groups'), findsOneWidget);
      expect(find.text('Directory'), findsOneWidget);
      for (final label in [
        'Add a group',
        'Link an existing group',
        'Community admins',
        'Community settings',
      ]) {
        expect(find.text(label), findsNothing, reason: label);
      }
    });

    testWidgets('an archived community offers no changes', (tester) async {
      await open(tester, makeCommunity(archived: true));
      expect(find.text('Add a group'), findsNothing);
      expect(find.text('Archive community'), findsNothing);
      expect(find.textContaining('Archived'), findsWidgets);
    });

    testWidgets(
      'the admin sees today at a glance: coverage, open places, who is away',
      (tester) async {
        final c = FakeCommunitiesApi()
          ..communityValue = makeCommunity()
          ..overviewValue = const CommunityOverview(
            groups: [
              GroupCoverage(
                id: 'g1',
                name: 'Station A',
                adminName: 'Bob',
                members: 8,
                required: 10,
                filled: 7,
                openPlaces: 3,
                away: 2,
                needsReplacement: 1,
                schedulesToday: 1,
              ),
              GroupCoverage(
                id: 'g2',
                name: 'Station B',
                adminName: 'Carol',
                members: 5,
                required: 0,
                filled: 0,
                openPlaces: 0,
                away: 0,
                needsReplacement: 0,
                schedulesToday: 0,
              ),
            ],
            totals: (
              groups: 2,
              members: 13,
              required: 10,
              filled: 7,
              openPlaces: 3,
              away: 2,
              needsReplacement: 1,
            ),
          );
        await open(tester, makeCommunity(), api: c);
        expect(find.byKey(const Key('community-overview')), findsOneWidget);
        expect(find.text('Today in the community'), findsOneWidget);
        expect(find.byKey(const Key('overview-total')), findsOneWidget);
        expect(find.text('7 of 10'), findsWidgets);
        expect(find.text('Open places: 3'), findsOneWidget);
        expect(find.text('People away: 2'), findsOneWidget);
        expect(find.text('Need a replacement: 1'), findsOneWidget);
        expect(find.text('Station A'), findsWidgets);
        expect(find.text('No schedule today'), findsOneWidget);
      },
    );

    testWidgets('a plain member does not see the overview', (tester) async {
      await open(tester, makeCommunity(isAdmin: false));
      expect(find.byKey(const Key('community-overview')), findsNothing);
    });

    testWidgets('the shared schedules of the groups are listed, read-only', (
      tester,
    ) async {
      final c = FakeCommunitiesApi()
        ..scheduleList = [
          CommunitySchedule(
            id: 's1',
            groupId: 'g1',
            groupName: 'Station A',
            name: 'Week 49',
            startDate: DateTime.utc(2026, 12, 1),
            endDate: DateTime.utc(2026, 12, 7),
            slotCount: 21,
            filledCount: 18,
          ),
          CommunitySchedule(
            id: 's2',
            groupId: 'g2',
            groupName: 'Station B',
            name: 'Nights',
            startDate: DateTime.utc(2026, 12, 1),
            endDate: DateTime.utc(2026, 12, 7),
            slotCount: 7,
            filledCount: 7,
          ),
        ];
      await pumpScreen(
        tester,
        const CommunitySchedulesScreen(communityId: 'c1', groupId: 'g1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      expect(find.text('Week 49'), findsOneWidget);
      expect(find.text('Nights'), findsNothing); // only the chosen group
      expect(find.textContaining('Station A'), findsOneWidget);
      expect(find.textContaining('18 of 21 filled'), findsOneWidget);
    });

    testWidgets('the community header has a Home button back to the chats', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const CommunityHomeScreen(communityId: 'c1'),
          ),
          GoRoute(
            path: '/chats',
            builder: (_, _) => const Scaffold(body: Text('the chats')),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            groupsApiProvider.overrideWithValue(FakeGroupsApi()),
            communitiesApiProvider.overrideWithValue(
              FakeCommunitiesApi()..communityValue = makeCommunity(),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('community-home')));
      await tester.pumpAndSettle();
      expect(find.text('the chats'), findsOneWidget);
    });

    testWidgets('the community has a bottom bar with its main places', (
      tester,
    ) async {
      await open(tester, makeCommunity());
      final bar = find.byKey(const Key('community-bottom-nav'));
      expect(bar, findsOneWidget);
      for (final label in ['Overview', 'Groups', 'Duty & Task', 'Notices']) {
        expect(
          find.descendant(of: bar, matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
      expect(find.byKey(const Key('super-admin-card')), findsOneWidget);
    });

    testWidgets('archiving is in the settings, asks first, then archives', (
      tester,
    ) async {
      final api = FakeCommunitiesApi()..communityValue = makeCommunity();
      await pumpScreen(
        tester,
        const CommunitySettingsScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: api,
      );
      await tester.ensureVisible(find.byKey(const Key('archive-community')));
      await tester.tap(find.byKey(const Key('archive-community')));
      await tester.pumpAndSettle();
      expect(find.text('Archive Kigali Police?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Archive'));
      await tester.pumpAndSettle();
      expect(api.calls, ['archive:c1']);
    });

    testWidgets('shows "not found" when the server hides the community', (
      tester,
    ) async {
      final c = _Hidden();
      await pumpScreen(
        tester,
        const CommunityHomeScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      expect(find.text('This could not be found.'), findsOneWidget);
    });
  });

  group('groups of a community', () {
    testWidgets('tapping one of my groups opens the chat area of that group', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final c = FakeCommunitiesApi()
        ..communityValue = makeCommunity(isAdmin: false)
        ..groupList = [cg('g1', 'Station A')];
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const CommunityGroupsScreen(communityId: 'c1'),
          ),
          GoRoute(
            path: '/chat/:id',
            builder: (_, state) =>
                Scaffold(body: Text('chat ${state.pathParameters['id']}')),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            groupsApiProvider.overrideWithValue(FakeGroupsApi()),
            communitiesApiProvider.overrideWithValue(c),
            chatApiProvider.overrideWithValue(_GroupChatOnly()),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Station A'));
      await tester.pumpAndSettle();
      expect(find.text('chat conv-g1'), findsOneWidget);
    });

    testWidgets('puts my groups first and greys out the others', (
      tester,
    ) async {
      final c = FakeCommunitiesApi()
        ..communityValue = makeCommunity(isAdmin: false)
        ..groupList = [
          cg('g1', 'Station A'),
          cg('g2', 'Station B', isMember: false, admin: 'Carol'),
        ];
      await pumpScreen(
        tester,
        const CommunityGroupsScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      expect(find.text('Station A'), findsOneWidget);
      expect(find.text('Station B'), findsOneWidget);
      expect(find.textContaining('Not a member'), findsOneWidget);
      expect(find.textContaining('Admin: Carol'), findsOneWidget);
      expect(
        find.byType(PopupMenuButton<String>),
        findsNothing,
      ); // not an admin
    });

    testWidgets(
      'the community admin can change a group admin or remove a group',
      (tester) async {
        final c = FakeCommunitiesApi()
          ..communityValue = makeCommunity()
          ..groupList = [cg('g2', 'Station B', isMember: false)]
          ..directoryList = [person('u9', 'Carol')];
        await pumpScreen(
          tester,
          const CommunityGroupsScreen(communityId: 'c1'),
          api: FakeGroupsApi(),
          communities: c,
        );
        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Change admin'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Carol'));
        await tester.pumpAndSettle();
        expect(c.calls, ['setGroupAdmin:g2:u9']);

        c.calls.clear();
        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove from community'));
        await tester.pumpAndSettle();
        expect(
          find.text('Remove Station B from the community?'),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Remove'));
        await tester.pumpAndSettle();
        expect(c.calls, ['removeGroup:g2']);
      },
    );
  });

  group('directory', () {
    testWidgets('shows names, ranks and groups, and never a phone number', (
      tester,
    ) async {
      final c = FakeCommunitiesApi()
        ..directoryList = [
          person('u1', 'Alice', admin: true),
          person('u2', 'Bob', rank: 'Sergeant', groups: ['Station A']),
          person('u3', 'Carol', groups: ['Station B', 'Night Patrol']),
        ];
      await pumpScreen(
        tester,
        const DirectoryScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      expect(find.text('Sergeant · Station A'), findsOneWidget);
      expect(find.text('Station B, Night Patrol'), findsOneWidget);
      expect(find.text('Community admin'), findsOneWidget);
      expect(find.textContaining('+250'), findsNothing);
    });

    testWidgets('searches by name', (tester) async {
      final c = FakeCommunitiesApi()
        ..directoryList = [person('u2', 'Bob'), person('u3', 'Carol')];
      await pumpScreen(
        tester,
        const DirectoryScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      await tester.enterText(find.byType(TextField), 'car');
      await tester.pumpAndSettle();
      expect(find.text('Carol'), findsOneWidget);
      expect(find.text('Bob'), findsNothing);
      expect(c.calls, contains('search:car'));
    });

    testWidgets('says so when nobody matches', (tester) async {
      await pumpScreen(
        tester,
        const DirectoryScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
      );
      expect(find.text('No one found.'), findsOneWidget);
    });
  });

  group('add a group with an admin', () {
    testWidgets('defaults to running the group yourself', (tester) async {
      final c = FakeCommunitiesApi();
      await pumpScreen(
        tester,
        const AddCommunityGroupScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      expect(find.text('Me (I will run the group)'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Station A');
      await tester.tap(find.text('Create group'));
      await tester.pumpAndSettle();
      expect(c.calls, ['createGroup:Station A:Africa/Kigali:null']);
    });

    testWidgets(
      'lets the community admin pick the person who will administer it',
      (tester) async {
        final c = FakeCommunitiesApi()..directoryList = [person('u2', 'Bob')];
        await pumpScreen(
          tester,
          const AddCommunityGroupScreen(communityId: 'c1'),
          api: FakeGroupsApi(),
          communities: c,
        );
        await tester.enterText(find.byType(TextField).first, 'Station A');
        await tester.tap(find.text('Me (I will run the group)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bob'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Create group'));
        await tester.pumpAndSettle();
        expect(c.calls, ['createGroup:Station A:Africa/Kigali:u2']);
      },
    );

    testWidgets('needs a group name', (tester) async {
      final c = FakeCommunitiesApi();
      await pumpScreen(
        tester,
        const AddCommunityGroupScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      await tester.tap(find.text('Create group'));
      await tester.pump();
      expect(find.text('Please enter a group name.'), findsOneWidget);
      expect(c.calls, isEmpty);
    });
  });

  group('linking existing groups', () {
    testWidgets('can create the community code when there is none', (
      tester,
    ) async {
      final c = FakeCommunitiesApi();
      await pumpScreen(
        tester,
        const CommunityLinksScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      await tester.tap(find.text('Create link'));
      await tester.pumpAndSettle();
      expect(c.calls, ['createCode']);
      expect(find.text('jcNEWCODE0123456789'), findsOneWidget);
    });

    testWidgets('invites a group by its code and answers requests', (
      tester,
    ) async {
      final c = FakeCommunitiesApi()
        ..code = 'jcEXISTING'
        ..requests = [
          const LinkRequestView(
            id: 'l1',
            groupName: 'Gina Group',
            direction: 'GROUP_REQUEST',
            requestedByName: 'Gina',
          ),
        ];
      await pumpScreen(
        tester,
        const CommunityLinksScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      expect(find.text('Gina Group wants to join'), findsOneWidget);
      await tester.tap(find.byTooltip('Approve'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Reject'));
      await tester.pumpAndSettle();
      expect(c.calls, ['decideLink:l1:true', 'decideLink:l1:false']);

      c.calls.clear();
      await tester.enterText(
        find.widgetWithText(TextField, 'Group invite code'),
        'jlGROUPCODE',
      );
      await tester.tap(find.text('Send invitation'));
      await tester.pumpAndSettle();
      expect(c.calls, ['inviteGroup:jlGROUPCODE']);
    });
  });

  group('community admins', () {
    testWidgets('shows the creator, and lets an admin remove a co-admin', (
      tester,
    ) async {
      final c = FakeCommunitiesApi()
        ..communityValue = makeCommunity()
        ..adminList = const [
          CommunityAdminView(
            userId: 'u1',
            displayName: 'Alice',
            isCreator: true,
          ),
          CommunityAdminView(
            userId: 'u2',
            displayName: 'Bob',
            isCreator: false,
          ),
        ];
      await pumpScreen(
        tester,
        const CommunityAdminsScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      expect(find.text('Creator'), findsOneWidget);
      await tester.tap(find.byTooltip('Remove admin'));
      await tester.pumpAndSettle();
      expect(c.calls, ['removeAdmin:u2']);
    });

    testWidgets('a non-admin can look but not change', (tester) async {
      final c = FakeCommunitiesApi()
        ..communityValue = makeCommunity(isAdmin: false)
        ..adminList = const [
          CommunityAdminView(
            userId: 'u1',
            displayName: 'Alice',
            isCreator: true,
          ),
          CommunityAdminView(
            userId: 'u2',
            displayName: 'Bob',
            isCreator: false,
          ),
        ];
      await pumpScreen(
        tester,
        const CommunityAdminsScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      expect(find.text('Add an admin'), findsNothing);
      expect(find.byTooltip('Remove admin'), findsNothing);
    });
  });

  group('inbox: admin requests and community invitations', () {
    testWidgets('lets me accept or decline an admin request', (tester) async {
      final c = FakeCommunitiesApi()
        ..assignments = const [
          AdminAssignmentView(
            id: 'a1',
            groupId: 'g1',
            groupName: 'Station A',
            communityId: 'c1',
            communityName: 'Kigali Police',
            assignedByName: 'Alice',
          ),
        ];
      await pumpScreen(
        tester,
        const InvitationsScreen(),
        api: FakeGroupsApi(),
        communities: c,
      );
      expect(find.text('Admin of Station A'), findsOneWidget);
      expect(
        find.text('Alice asked you to administer this group in Kigali Police.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();
      expect(c.calls, ['respondAssignment:a1:true']);
    });

    testWidgets('lets a group admin answer a community invitation', (
      tester,
    ) async {
      final c = FakeCommunitiesApi()
        ..invites = const [
          CommunityInviteView(
            id: 'l1',
            groupId: 'g1',
            groupName: 'Gina Group',
            communityId: 'c1',
            communityName: 'Kigali Police',
          ),
        ];
      await pumpScreen(
        tester,
        const InvitationsScreen(),
        api: FakeGroupsApi(),
        communities: c,
      );
      expect(find.text('Community invitations'), findsOneWidget);
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(c.calls, ['respondInvite:l1:false']);
    });
  });

  group('join a community from a group', () {
    testWidgets('sends the community code', (tester) async {
      final c = FakeCommunitiesApi();
      await pumpScreen(
        tester,
        const JoinCommunityScreen(groupId: 'g1'),
        api: FakeGroupsApi(),
        communities: c,
      );
      await tester.enterText(find.byType(TextField), '  jcCODE123456  ');
      await tester.tap(find.text('Send request'));
      await tester.pump();
      expect(c.calls, ['requestToJoin:g1:jcCODE123456']);
    });

    testWidgets(
      'shows the server message when the group already has a community',
      (tester) async {
        final c = FakeCommunitiesApi()
          ..failWith = const PostgrestException(
            message: 'this group already belongs to a community',
            code: 'P0001',
          );
        await pumpScreen(
          tester,
          const JoinCommunityScreen(groupId: 'g1'),
          api: FakeGroupsApi(),
          communities: c,
        );
        await tester.enterText(find.byType(TextField), 'jcCODE123456');
        await tester.tap(find.text('Send request'));
        await tester.pumpAndSettle();
        expect(
          find.text('this group already belongs to a community'),
          findsOneWidget,
        );
      },
    );
  });

  group('group dashboard', () {
    GroupSummary groupIn({bool admin = true, String? community}) =>
        GroupSummary(
          id: 'g1',
          name: 'Station A',
          timezone: 'Africa/Kigali',
          isAdmin: admin,
          memberCount: 3,
          communityId: community == null ? null : 'c1',
          communityName: community,
        );

    FakeGroupsApi apiFor(GroupSummary g, {Set<String>? perms}) {
      final api = FakeGroupsApi()
        ..groups = [g]
        ..memberList = [member('me', 'Alice', isAdmin: g.isAdmin)];
      if (perms != null) api.permissions = perms;
      return api;
    }

    Future<void> show(WidgetTester tester, FakeGroupsApi api) => pumpScreen(
      tester,
      const GroupInfoScreen(groupId: 'g1'),
      api: api,
      overrides: [_profile],
    );

    testWidgets('the admin sees all manage tools and the planning tiles', (
      tester,
    ) async {
      await show(tester, apiFor(groupIn()));
      for (final label in [
        'Add member',
        'Invite link / QR code',
        'Join requests',
        'Join a community',
        'Duty',
        'Requests',
        'Statistics',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // Everything on the group dashboard is built now.
      // The top links bar and the tiles both carry these.
      for (final label in ['View schedule', 'Task', 'Group settings']) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      expect(
        find.text('Leaders & roles'),
        findsNothing,
      ); // link removed for now
      expect(find.text('Soon'), findsNothing);
      expect(find.text('My status'), findsOneWidget);
      expect(find.text('Swaps'), findsOneWidget);
      expect(find.text('My statistics'), findsOneWidget);
    });

    testWidgets('"Join with code" only exists for groups in a community', (
      tester,
    ) async {
      await show(tester, apiFor(groupIn()));
      expect(find.text('Join with code'), findsNothing);
    });

    testWidgets('a group in a community shows it and offers to leave it', (
      tester,
    ) async {
      final api = apiFor(groupIn(community: 'Kigali Police'));
      await show(tester, api);
      expect(find.text('Part of Kigali Police'), findsOneWidget);
      expect(find.text('Join with code'), findsOneWidget);
      expect(find.text('Join a community'), findsNothing);
      expect(find.text('Leave community'), findsOneWidget);
    });

    testWidgets(
      'a leader with only HANDLE_REQUESTS sees requests and the shared schedules',
      (tester) async {
        await show(
          tester,
          apiFor(groupIn(admin: false), perms: {'HANDLE_REQUESTS'}),
        );
        expect(find.text('Requests'), findsOneWidget);
        // Every member can read shared schedules.
        expect(find.text('View schedule'), findsWidgets);
        for (final label in [
          'Duty',
          'Statistics',
          'Group settings',
          'Add member',
          'Join a community',
        ]) {
          expect(find.text(label), findsNothing, reason: label);
        }
      },
    );

    testWidgets('a plain member sees no management tools', (tester) async {
      await show(tester, apiFor(groupIn(admin: false), perms: <String>{}));
      expect(find.text('Leaders & roles'), findsNothing);
      expect(find.text('Members'), findsOneWidget); // in the links bar
      expect(find.text('Soon'), findsNothing);
      expect(find.text('Add member'), findsNothing);
    });
  });
}

/// Server that hides the community: outsiders get "not found" (404).
class _Hidden extends FakeCommunitiesApi {
  @override
  Future<CommunitySummary> community(String communityId) async =>
      throw const PostgrestException(message: 'not found', code: 'PT404');
}
