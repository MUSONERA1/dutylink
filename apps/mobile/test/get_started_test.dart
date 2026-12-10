import 'package:dutylink/features/communities/announcements_api.dart';
import 'package:dutylink/features/communities/communities_models.dart';
import 'package:dutylink/features/communities/community_get_started.dart';
import 'package:dutylink/features/communities/library_api.dart';
import 'package:dutylink/features/duties/routine.dart';
import 'package:dutylink/features/requests/request_types.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'communities_test_helpers.dart';
import 'groups_test_helpers.dart';

class _Library implements LibraryApi {
  _Library(this.list);
  final List<LibraryItem> list;
  @override
  Future<List<LibraryItem>> items(String communityId) async => list;
  @override
  Future<void> createDuty(
    String communityId, {
    required String title,
    required String color,
    required List<PostTemplate> posts,
    required List<String> groupIds,
  }) async {}
  @override
  Future<void> createTask(
    String communityId, {
    required String title,
    String? description,
    required String timing,
    required DateTime start,
    DateTime? end,
    Routine? routine,
    required List<String> groupIds,
  }) async {}
  @override
  Future<void> createForm(
    String communityId, {
    required String title,
    String? description,
    required bool asksDates,
    required bool makesUnavailable,
    required List<FormQuestion> fields,
    required List<String> groupIds,
  }) async {}

  @override
  Future<void> updateForm(
    String itemId, {
    required String title,
    String? description,
    required bool asksDates,
    required bool makesUnavailable,
    required List<FormQuestion> fields,
  }) async {}

  @override
  Future<void> publish(String itemId, List<String> groupIds) async {}
  @override
  Future<void> removeDutyGroup(String itemId, String groupId) async {}
  @override
  Future<void> updateDuty(
    String itemId, {
    required String title,
    required String color,
    required List<PostTemplate> posts,
  }) async {}
  @override
  Future<void> updateTask(
    String itemId, {
    required String title,
    String? description,
    required String timing,
    required DateTime start,
    DateTime? end,
    Routine? routine,
  }) async {}
}

class _Announcements implements AnnouncementsApi {
  @override
  Future<void> delete(String announcementId) async {}

  _Announcements(this.list);
  final List<CommunityAnnouncement> list;
  @override
  Future<List<CommunityAnnouncement>> community(String communityId) async =>
      list;
  @override
  Future<void> send(
    String communityId, {
    required String title,
    required String body,
    required List<String> groupIds,
  }) async {}
  @override
  Future<void> forward(
    String announcementId,
    String groupId, {
    String? note,
  }) async {}
  @override
  Future<List<GroupAnnouncement>> group(String groupId) async => [];
  @override
  Future<void> sendToGroup(
    String groupId, {
    required String title,
    required String body,
  }) async {}
}

LibraryItem _duty() => LibraryItem.fromJson({
  'id': 'l1',
  'kind': 'DUTY',
  'title': 'Security',
  'created_at': '2026-11-20T10:00:00Z',
  'groups': [],
  'template': {'color': '#1B3168', 'posts': []},
});

CommunityAnnouncement _announcement() => CommunityAnnouncement(
  id: 'a1',
  title: 'Parade',
  body: 'x',
  createdAt: DateTime.utc(2026, 11, 20),
  groups: const [],
);

void main() {
  Future<void> open(
    WidgetTester tester, {
    List<CommunityGroupView> groups = const [],
    List<LibraryItem> library = const [],
    List<CommunityAnnouncement> announced = const [],
  }) => pumpScreen(
    tester,
    const Scaffold(body: CommunityGetStarted(communityId: 'c1')),
    api: FakeGroupsApi(),
    communities: FakeCommunitiesApi()..groupList = groups,
    overrides: [
      libraryApiProvider.overrideWithValue(_Library(library)),
      announcementsApiProvider.overrideWithValue(_Announcements(announced)),
    ],
  );

  testWidgets('a new community starts with the first step and its button', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.byKey(const Key('step-group-todo')), findsOneWidget);
    expect(find.byKey(const Key('step-duty-todo')), findsOneWidget);
    expect(find.byKey(const Key('step-announce-todo')), findsOneWidget);
    // One clear next step: making a group.
    expect(
      find.descendant(
        of: find.byKey(const Key('get-started-next')),
        matching: find.text('Add a group'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('each step ticks itself off and the button moves to the next', (
    tester,
  ) async {
    await open(
      tester,
      groups: [
        const CommunityGroupView(
          id: 'g1',
          name: 'A',
          memberCount: 1,
          adminName: 'Bob',
          isMember: true,
        ),
      ],
    );
    expect(find.byKey(const Key('step-group-done')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('get-started-next')),
        matching: find.text('New duty'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the card goes away when everything is done', (tester) async {
    await open(
      tester,
      groups: [
        const CommunityGroupView(
          id: 'g1',
          name: 'A',
          memberCount: 1,
          adminName: 'Bob',
          isMember: true,
        ),
      ],
      library: [_duty()],
      announced: [_announcement()],
    );
    expect(find.byKey(const Key('get-started')), findsNothing);
  });
}
