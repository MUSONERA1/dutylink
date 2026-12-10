import 'dart:typed_data';

import 'package:dutylink/features/communities/communities_api.dart';
import 'package:dutylink/features/groups/groups_api.dart';
import 'package:dutylink/features/groups/groups_models.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'communities_test_helpers.dart';

/// In-memory stand-in for the server; records every call.
class FakeGroupsApi implements GroupsApi {
  List<GroupSummary> groups = [];
  List<GroupMemberView> memberList = [];
  List<InvitationView> invitations = [];
  List<JoinRequestView> requests = [];
  String? link;
  Object? failWith;
  InvitePreview preview = const InvitePreview(
    groupName: 'Station A',
    communityName: 'Kigali Police',
    adminName: 'Alice',
    memberCount: 12,
  );

  /// Permissions the signed-in user has in the group (default: everything, like an admin).
  Set<String> permissions = {
    'MANAGE_MEMBERS',
    'MANAGE_ROLES',
    'MANAGE_DUTIES',
    'SCHEDULE',
    'MANAGE_TASKS',
    'HANDLE_REQUESTS',
    'VIEW_STATS',
    'JOINT_SCHEDULE',
    'MANAGE_GROUP_SETTINGS',
  };
  List<RoleView> roleList = [];
  GroupSettings settingsValue = const GroupSettings(
    name: 'Station A',
    timezone: 'Africa/Kigali',
  );

  final calls = <String>[];

  void _record(String call) {
    calls.add(call);
    if (failWith != null) throw failWith!;
  }

  @override
  Future<List<GroupSummary>> myGroups() async => groups;

  @override
  Future<String> createGroup({
    required String name,
    String? description,
    required String timezone,
  }) async {
    _record('createGroup:$name:$timezone');
    return 'new-group';
  }

  @override
  Future<List<GroupMemberView>> members(String groupId) async => memberList;

  @override
  Future<int> invite(String groupId, List<String> userIds) async {
    _record('invite:$groupId:${userIds.join(",")}');
    return userIds.length;
  }

  @override
  Future<List<InvitationView>> myInvitations() async => invitations;

  @override
  Future<void> respond(String invitationId, {required bool accept}) async =>
      _record('respond:$invitationId:$accept');

  @override
  Future<String> createInviteLink(String groupId) async {
    _record('createLink:$groupId');
    return link = 'jlNEWTOKEN0123456789abcdef';
  }

  @override
  Future<String?> getInviteLink(String groupId) async => link;

  @override
  Future<void> revokeInviteLink(String groupId) async {
    _record('revokeLink:$groupId');
    link = null;
  }

  @override
  Future<InvitePreview> previewInviteLink(String token) async {
    _record('preview:$token');
    return preview;
  }

  @override
  Future<String> joinViaLink(String token, {String? note}) async {
    _record(note == null ? 'join:$token' : 'join:$token:$note');
    return 'request-1';
  }

  @override
  Future<List<JoinRequestView>> joinRequests(String groupId) async => requests;

  @override
  Future<void> decideJoinRequest(
    String requestId, {
    required bool approve,
  }) async => _record('decide:$requestId:$approve');

  @override
  Future<void> removeMember(String groupId, String userId) async =>
      _record('remove:$groupId:$userId');

  @override
  Future<void> leave(String groupId) async => _record('leave:$groupId');

  @override
  Future<void> transferAdmin(String groupId, String userId) async =>
      _record('transfer:$groupId:$userId');

  @override
  Future<void> uploadGroupPhoto(String groupId, Uint8List jpegBytes) async =>
      _record('photo:$groupId');

  @override
  Future<String?> photoUrl(String path) async => null;

  @override
  Future<Set<String>> myPermissions(String groupId) async => permissions;

  @override
  Future<List<RoleView>> roles(String groupId) async => roleList;

  @override
  Future<String> createRole(
    String groupId, {
    required String name,
    required int rank,
    required List<String> permissions,
  }) async {
    _record('createRole:$name:$rank:${permissions.join(",")}');
    return 'new-role';
  }

  @override
  Future<void> updateRole(
    String roleId, {
    required String name,
    required int rank,
    required List<String> permissions,
  }) async =>
      _record('updateRole:$roleId:$name:$rank:${permissions.join(",")}');

  @override
  Future<void> deleteRole(String roleId) async => _record('deleteRole:$roleId');

  @override
  Future<void> assignRole(
    String groupId,
    String userId,
    String? roleId,
  ) async => _record('assignRole:$userId:$roleId');

  @override
  Future<void> setMemberDetails(
    String groupId,
    String userId, {
    String? rankTitle,
    List<String> tags = const [],
  }) async => _record('details:$userId:$rankTitle:${tags.join("|")}');

  @override
  Future<GroupSettings> groupSettings(String groupId) async => settingsValue;

  @override
  Future<void> updateGroup(
    String groupId, {
    String? name,
    String? description,
    String? timezone,
    Map<String, Object>? settings,
  }) async => _record('updateGroup:$name:$timezone:$settings');
}

GroupSummary makeGroup({
  String id = 'g1',
  String name = 'Station A',
  bool isAdmin = true,
  int memberCount = 3,
}) => GroupSummary(
  id: id,
  name: name,
  timezone: 'Africa/Kigali',
  isAdmin: isAdmin,
  memberCount: memberCount,
);

GroupMemberView member(
  String id,
  String name, {
  bool isAdmin = false,
  String? rank,
  String? roleId,
  String? roleName,
  bool schedulable = true,
}) => GroupMemberView(
  userId: id,
  displayName: name,
  isAdmin: isAdmin,
  rankTitle: rank,
  roleId: roleId,
  roleName: roleName,
  schedulable: schedulable,
);

Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  required FakeGroupsApi api,
  FakeCommunitiesApi? communities,
  List<Override> overrides = const [],

  /// Set to draw with the app's own theme on a phone-sized screen (see the smoke tests).
  ThemeData? theme,
  Size size = const Size(800, 2400),
}) async {
  // A tall screen so long lists are fully built and tappable.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        groupsApiProvider.overrideWithValue(api),
        communitiesApiProvider.overrideWithValue(
          communities ?? FakeCommunitiesApi(),
        ),
        ...overrides,
      ],
      child: MaterialApp(
        theme: theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
