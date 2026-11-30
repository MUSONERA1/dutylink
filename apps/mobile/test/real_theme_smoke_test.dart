// Draws the screens people use every day with the app's own theme on a small phone (360 x 640 and
// the keyboard-free case). The theme makes every filled and outlined button as wide as its parent;
// a screen that puts such a button beside other widgets breaks on a real phone while a plain-theme
// test passes. These tests fail on that, and on any overflow, before a person sees it.
import 'package:dutylink/app/theme.dart';
import 'package:dutylink/features/chat/chat_api.dart';
import 'package:dutylink/features/chat/chat_screen.dart';
import 'package:dutylink/features/chat/chats_screen.dart';
import 'package:dutylink/features/communities/announcements_api.dart';
import 'package:dutylink/features/communities/announcements_screens.dart';
import 'package:dutylink/features/communities/communities_models.dart';
import 'package:dutylink/features/communities/community_groups_screen.dart';
import 'package:dutylink/features/communities/community_home_screen.dart';
import 'package:dutylink/features/communities/library_api.dart';
import 'package:dutylink/features/communities/library_detail_screen.dart';
import 'package:dutylink/features/communities/library_screens.dart';
import 'package:dutylink/features/duties/duties_api.dart';
import 'package:dutylink/features/duties/duties_screen.dart';
import 'package:dutylink/features/duties/duty_detail_screen.dart';
import 'package:dutylink/features/groups/group_info_screen.dart';
import 'package:dutylink/features/groups/join_requests_screen.dart';
import 'package:dutylink/features/groups/join_screen.dart';
import 'package:dutylink/features/groups/members_screen.dart';
import 'package:dutylink/features/home/attention.dart';
import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/features/myduties/my_duties_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/requests/my_status_screen.dart';
import 'package:dutylink/features/requests/request_types.dart';
import 'package:dutylink/features/requests/requests_api.dart';
import 'package:dutylink/features/rosters/roster_data_screens.dart';
import 'package:dutylink/features/rosters/rosters_api.dart';
import 'package:dutylink/features/rosters/rosters_screens.dart';
import 'package:dutylink/features/tasks/task_assignments_screen.dart';
import 'package:dutylink/features/tasks/task_roster_screen.dart';
import 'package:dutylink/features/tasks/tasks_api.dart';
import 'package:dutylink/features/tasks/tasks_screen.dart';
import 'package:dutylink/features/groups/groups_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'announcements_test.dart' show FakeAnnouncementsApi;
import 'chat_test.dart' show FakeChatApi, conv;
import 'communities_test_helpers.dart';
import 'duties_test.dart' show FakeDutiesApi, stationSecurity;
import 'groups_test_helpers.dart';
import 'library_test.dart' show FakeLibraryApi, duty;
import 'requests_test.dart' show FakeRequestsApi;
import 'tables_and_request_kinds_test.dart'
    show FakeRequestTypesApi, FakeRostersApi;
import 'tasks_test.dart' show FakeTasksApi, occ, task;

class _Attention implements AttentionApi {
  @override
  Future<List<AttentionItem>> items() async => const [
    AttentionItem(
      kind: 'availability_requests',
      groupId: 'g1',
      groupName: 'Station A',
      count: 2,
    ),
    AttentionItem(
      kind: 'tasks_unaccepted',
      groupId: 'g1',
      groupName: 'A very long group name for a small phone',
      count: 12,
    ),
  ];
}

class _NoDuties implements MyDutiesApi {
  @override
  dynamic noSuchMethod(Invocation invocation) => <Never>[];
}

void main() {
  final theme = buildTheme();
  const phone = Size(360, 640);

  // A community of two groups, an admin, with the fakes every screen below needs.
  FakeGroupsApi groups() => FakeGroupsApi()
    ..groups = [
      GroupSummary(
        id: 'g1',
        name: 'Station A',
        timezone: 'Africa/Kigali',
        isAdmin: true,
        memberCount: 3,
        communityId: 'c1',
        communityName: 'Kigali Police',
      ),
    ]
    ..requests = [
      JoinRequestView(
        id: 'r1',
        userId: 'u9',
        displayName: 'Erin Uwimana with a long name',
        createdAt: DateTime(2026, 11, 30),
        note:
            'Corporal from the night team at the north gate, transferred this week',
      ),
    ]
    ..memberList = [
      member('me', 'Alice', isAdmin: true),
      member('u2', 'Bob', rank: 'Sergeant'),
      member('u3', 'Carol'),
    ];

  FakeCommunitiesApi communities() => FakeCommunitiesApi()
    ..communityValue = makeCommunity()
    ..communities = [makeCommunity()]
    ..groupList = [
      CommunityGroupView(
        id: 'g1',
        name: 'Station A',
        memberCount: 3,
        adminName: 'Bob',
        isMember: true,
      ),
      CommunityGroupView(
        id: 'g2',
        name: 'Station B',
        memberCount: 5,
        adminName: 'Carol',
        isMember: false,
      ),
    ];

  final columns = [
    RosterColumn(
      name: 'Kitchen and dining room',
      people: 2,
      source: ColumnSource.people,
    ),
    RosterColumn(name: 'Gate', source: ColumnSource.people),
    RosterColumn(name: 'Meal of the day', listId: 'l1'),
  ];
  FakeRostersApi rosters() => FakeRostersApi()
    ..list = [
      Roster(
        id: 'ro1',
        name: 'Cleaning of the whole station every week',
        days: const [1, 2, 3, 4, 5, 6, 7],
        columns: columns,
        canEdit: true,
        lastSharedStart: DateTime.utc(2026, 11, 23),
      ),
    ]
    ..dataLists = [
      const RosterList(
        id: 'l1',
        name: 'Meals of the station kitchen',
        items: ['Rice with beans and vegetables', 'Chapati', 'Matoke'],
        usedBy: ['Cleaning of the whole station every week'],
      ),
    ]
    ..sheetOf = ((w, end) => RosterSheet(
      rosterId: 'ro1',
      name: 'Cleaning of the whole station every week',
      rowKind: RowKind.weekdays,
      columns: columns,
      periodStart: mondayOf(w),
      periodEnd: mondayOf(w).add(const Duration(days: 6)),
      rows: [
        for (var d = 1; d <= 7; d++)
          SheetRow(
            key: '$d',
            label: '',
            date: mondayOf(w).add(Duration(days: d - 1)),
          ),
      ],
      status: 'DRAFT',
      canEdit: true,
      cells: {
        '1|0|0': ['me', 'u2'],
        '1|0|1': ['u3'],
        '1|1|2': ['Rice with beans and vegetables'],
      },
      names: const {'me': 'Alice', 'u2': 'Bob', 'u3': 'Carol'},
      lines: 2,
      lineNames: const ['Morning shift', 'Evening shift'],
      lists: const {
        'l1': ['Rice with beans and vegetables', 'Chapati'],
      },
    ))
    ..byRoster['ro2'] = ((w, end) => RosterSheet(
      rosterId: 'ro2',
      name: 'Teams for the whole month of December',
      rowKind: RowKind.custom,
      columns: columns,
      periodStart: w,
      periodEnd: end ?? w.add(const Duration(days: 30)),
      rows: const [
        SheetRow(key: '0', label: 'Team A with a rather long name'),
        SheetRow(key: '1', label: 'Team B'),
      ],
      status: 'NEW',
      canEdit: true,
      cells: const {},
      names: const {'me': 'Alice', 'u2': 'Bob', 'u3': 'Carol'},
    ));
  const kinds = [
    RequestType(
      id: 't-sick',
      name: 'Sick',
      kind: 'SICK',
      makesUnavailable: true,
      active: true,
      approvers: [(id: 'u2', name: 'Bob'), (id: 'u3', name: 'Carol')],
    ),
    RequestType(
      id: 't-break',
      name: 'Break',
      kind: 'BREAK',
      makesUnavailable: true,
      active: true,
    ),
    RequestType(
      id: 't-train',
      name: 'Training outside the station',
      kind: 'OTHER',
      makesUnavailable: false,
      active: true,
    ),
  ];

  final me = Profile(
    id: 'me',
    phoneE164: '+250788000001',
    displayName: 'Alice',
  );

  Future<void> draws(
    WidgetTester tester,
    Widget screen, {
    List<Override> extra = const [],
  }) async {
    await pumpScreen(
      tester,
      screen,
      api: groups(),
      communities: communities(),
      theme: theme,
      size: phone,
      overrides: [
        profileProvider.overrideWith((ref) async => me),
        tasksApiProvider.overrideWithValue(
          FakeTasksApi()
            ..list = [
              task('1', 'Clean the armory'),
              task('2', 'Report', timing: 'ONCE'),
            ]
            ..mine = [
              occ(
                'a',
                'Clean the armory',
                date: '2026-12-02',
                accepted: false,
                taskId: 't1',
              ),
              occ('b', 'Gear check', date: '2026-12-02'),
            ],
        ),
        dutiesApiProvider.overrideWithValue(
          FakeDutiesApi()..duties = [stationSecurity()],
        ),
        libraryApiProvider.overrideWithValue(FakeLibraryApi()..list = [duty()]),
        announcementsApiProvider.overrideWithValue(FakeAnnouncementsApi()),
        chatApiProvider.overrideWithValue(
          FakeChatApi()
            ..chats = [
              conv(
                'c1',
                'GROUP',
                'Station A',
                groupId: 'g1',
                lastBody: 'Hello',
                lastKind: 'TEXT',
              ),
              conv('d1', 'DIRECT', 'Bob', lastBody: 'Thanks', lastKind: 'TEXT'),
            ],
        ),
        myDutiesApiProvider.overrideWithValue(_NoDuties()),
        attentionApiProvider.overrideWithValue(_Attention()),
        rostersApiProvider.overrideWithValue(rosters()),
        requestTypesApiProvider.overrideWithValue(
          FakeRequestTypesApi()..list = [...kinds],
        ),
        requestsApiProvider.overrideWithValue(FakeRequestsApi()),
        ...extra,
      ],
    );
    expect(tester.takeException(), isNull);
  }

  final screens = <String, Widget Function()>{
    'chats': () => const ChatsScreen(),
    'a group chat': () => const ChatScreen(conversationId: 'c1'),
    'duties and tasks of a person': () => const MyDutiesScreen(),
    'tasks of a group': () => const TasksScreen(groupId: 'g1'),
    'task assignment board': () => TaskRosterScreen(
      groupId: 'g1',
      taskId: '1',
      today: DateTime.utc(2026, 12, 2),
    ),
    'assigned tasks': () => const TaskAssignmentsScreen(groupId: 'g1'),
    'duties of a group': () => const DutiesScreen(groupId: 'g1'),
    'a duty of a group': () =>
        const DutyDetailScreen(groupId: 'g1', dutyId: 'd1'),
    'members': () => const MembersScreen(groupId: 'g1'),
    'group info': () => const GroupInfoScreen(groupId: 'g1'),
    'community overview': () => const CommunityHomeScreen(communityId: 'c1'),
    'community groups': () => const CommunityGroupsScreen(communityId: 'c1'),
    'community duties and tasks': () => const LibraryScreen(communityId: 'c1'),
    'a community duty': () =>
        const LibraryDutyDetailScreen(communityId: 'c1', itemId: 'l1'),
    'community announcements': () =>
        const CommunityAnnouncementsScreen(communityId: 'c1'),
    'group announcements': () => const GroupAnnouncementsScreen(groupId: 'g1'),
    'weekly tables': () => const RostersScreen(groupId: 'g1'),
    'making a weekly table': () => const RosterEditor(groupId: 'g1'),
    'a sheet of a table': () => RosterSheetScreen(
      groupId: 'g1',
      rosterId: 'ro1',
      today: DateTime(2026, 12, 2),
    ),
    'a sheet with rows of its own': () => RosterSheetScreen(
      groupId: 'g1',
      rosterId: 'ro2',
      today: DateTime(2026, 12, 2),
    ),
    'changing a table with rows of its own': () => RosterEditor(
      groupId: 'g1',
      existing: Roster(
        id: 'ro2',
        name: 'Teams',
        rowKind: RowKind.custom,
        rowNames: const ['Team A with a rather long name', 'Team B'],
        columns: columns,
        sheets: 2,
      ),
    ),
    'who can make tables': () => const TableMakersScreen(groupId: 'g1'),
    'the data of tables': () => const RosterListsScreen(groupId: 'g1'),
    'a list of data': () => const RosterListEditor(
      groupId: 'g1',
      existing: RosterList(id: 'l1', name: 'Meals', items: ['Rice', 'Beans']),
    ),
    'changing a table with lines and data': () => RosterEditor(
      groupId: 'g1',
      existing: Roster(
        id: 'ro1',
        name: 'Cleaning',
        columns: columns,
        lines: 2,
        lineNames: const ['Morning shift', 'Evening shift'],
      ),
    ),
    'asking to join a group': () =>
        const JoinScreen(initialToken: 'jlabcdef0123456789abcdef0123456789'),
    'people asking to join': () => const JoinRequestsScreen(groupId: 'g1'),
    'kinds of request': () => const RequestTypesScreen(groupId: 'g1'),
    'a kind of request': () =>
        RequestTypeEditor(groupId: 'g1', existing: kinds.first),
    'my availability': () => const MyStatusScreen(groupId: 'g1'),
  };

  for (final e in screens.entries) {
    testWidgets('${e.key}: draws with the real theme on a small phone', (
      tester,
    ) async {
      await draws(tester, e.value());
    });
  }
}
