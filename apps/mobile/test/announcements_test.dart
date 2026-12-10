import 'package:dutylink/features/communities/announcements_api.dart';
import 'package:dutylink/features/communities/announcements_screens.dart';
import 'package:dutylink/features/communities/communities_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'communities_test_helpers.dart';
import 'groups_test_helpers.dart';

class FakeAnnouncementsApi implements AnnouncementsApi {
  @override
  Future<void> delete(String announcementId) async =>
      calls.add('delete:$announcementId');

  List<CommunityAnnouncement> community_ = [];
  List<GroupAnnouncement> group_ = [];
  final calls = <String>[];

  @override
  Future<List<CommunityAnnouncement>> community(String communityId) async =>
      community_;

  @override
  Future<void> send(
    String communityId, {
    required String title,
    required String body,
    required List<String> groupIds,
  }) async => calls.add('send:$title:${groupIds.join("+")}');

  @override
  Future<void> forward(
    String announcementId,
    String groupId, {
    String? note,
  }) async => calls.add('forward:$announcementId:$groupId:${note ?? ""}');

  @override
  Future<List<GroupAnnouncement>> group(String groupId) async => group_;

  @override
  Future<void> sendToGroup(
    String groupId, {
    required String title,
    required String body,
  }) async => calls.add('group:$groupId:$title:$body');
}

CommunityAnnouncement parade({bool mine = false, bool forwarded = false}) =>
    CommunityAnnouncement(
      id: 'a1',
      title: 'Parade',
      body: 'Friday 8:00',
      createdAt: DateTime.utc(2026, 11, 20, 8),
      authorName: 'Alice',
      mine: mine,
      groups: [(id: 'g1', name: 'Station A', forwarded: forwarded)],
    );

CommunityGroupView _cg(String id, String name) => CommunityGroupView(
  id: id,
  name: name,
  memberCount: 3,
  adminName: 'Bob',
  isMember: true,
);

void main() {
  testWidgets('a group admin forwards a community announcement to members', (
    tester,
  ) async {
    final api = FakeAnnouncementsApi()..community_ = [parade()];
    final c = FakeCommunitiesApi()
      ..communityValue = makeCommunity(isAdmin: false);
    await pumpScreen(
      tester,
      const CommunityAnnouncementsScreen(communityId: 'c1'),
      api: FakeGroupsApi(),
      communities: c,
      overrides: [announcementsApiProvider.overrideWithValue(api)],
    );
    expect(find.text('Parade'), findsOneWidget);
    expect(find.text('Friday 8:00'), findsOneWidget);
    expect(find.byKey(const Key('announce-new')), findsNothing);
    await tester.tap(find.byKey(const Key('forward-Station A')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('forward-note')), 'Be there');
    await tester.tap(find.byKey(const Key('forward-confirm')));
    await tester.pumpAndSettle();
    expect(api.calls, ['forward:a1:g1:Be there']);
  });

  testWidgets('a forwarded announcement shows a badge instead of the button', (
    tester,
  ) async {
    final api = FakeAnnouncementsApi()..community_ = [parade(forwarded: true)];
    await pumpScreen(
      tester,
      const CommunityAnnouncementsScreen(communityId: 'c1'),
      api: FakeGroupsApi(),
      communities: FakeCommunitiesApi()
        ..communityValue = makeCommunity(isAdmin: false),
      overrides: [announcementsApiProvider.overrideWithValue(api)],
    );
    expect(find.byKey(const Key('forwarded-Station A')), findsOneWidget);
    expect(find.byKey(const Key('forward-Station A')), findsNothing);
  });

  testWidgets('the super admin writes to the admins of chosen groups', (
    tester,
  ) async {
    final api = FakeAnnouncementsApi();
    final c = FakeCommunitiesApi()
      ..communityValue = makeCommunity()
      ..groupList = [_cg('g1', 'Station A'), _cg('g2', 'Station B')];
    await pumpScreen(
      tester,
      const CommunityAnnouncementsScreen(communityId: 'c1'),
      api: FakeGroupsApi(),
      communities: c,
      overrides: [announcementsApiProvider.overrideWithValue(api)],
    );
    await tester.tap(find.byKey(const Key('announce-new')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('announce-title')), 'Parade');
    await tester.enterText(find.byKey(const Key('announce-body')), 'At 8');
    await tester.pump();
    // Nothing is sent until a group is chosen.
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('announce-send')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('group-Station B')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('announce-send')));
    await tester.pumpAndSettle();
    expect(api.calls, ['send:Parade:g2']);
  });

  testWidgets('members read the announcements area of their group', (
    tester,
  ) async {
    final api = FakeAnnouncementsApi()
      ..group_ = [
        GroupAnnouncement(
          id: 'x1',
          title: 'Parade',
          body: 'Friday 8:00',
          createdAt: DateTime.utc(2026, 11, 20, 9),
          authorName: 'Bob',
          fromCommunity: true,
        ),
      ];
    await pumpScreen(
      tester,
      const GroupAnnouncementsScreen(groupId: 'g1'),
      api: FakeGroupsApi()..groups = [makeGroup(isAdmin: false)],
      overrides: [announcementsApiProvider.overrideWithValue(api)],
    );
    expect(find.text('Parade'), findsOneWidget);
    expect(find.textContaining('From the community'), findsOneWidget);
    expect(find.byKey(const Key('announce-new')), findsNothing);
  });

  testWidgets('the group admin writes a new announcement for the group', (
    tester,
  ) async {
    final api = FakeAnnouncementsApi();
    await pumpScreen(
      tester,
      const GroupAnnouncementsScreen(groupId: 'g1'),
      api: FakeGroupsApi()..groups = [makeGroup()],
      overrides: [announcementsApiProvider.overrideWithValue(api)],
    );
    await tester.tap(find.byKey(const Key('announce-new')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('announce-title')), 'Kit');
    await tester.enterText(find.byKey(const Key('announce-body')), 'Boots');
    await tester.pump();
    await tester.tap(find.byKey(const Key('announce-send')));
    await tester.pumpAndSettle();
    expect(api.calls, ['group:g1:Kit:Boots']);
  });

  testWidgets(
    'the announcement page fits a small phone with the keyboard open',
    (tester) async {
      final c = FakeCommunitiesApi()
        ..communityValue = makeCommunity()
        ..groupList = [_cg('g1', 'Station A'), _cg('g2', 'Station B')];
      await pumpScreen(
        tester,
        const CommunityAnnouncementsScreen(communityId: 'c1'),
        api: FakeGroupsApi(),
        communities: c,
        overrides: [
          announcementsApiProvider.overrideWithValue(FakeAnnouncementsApi()),
        ],
      );
      tester.view.physicalSize = const Size(360, 640);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('announce-new')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('announce-send')).hitTestable(),
        findsOneWidget,
      );
      expect(find.byKey(const Key('announce-title')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
