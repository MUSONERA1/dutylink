import 'dart:typed_data';

import 'package:dutylink/features/groups/groups_api.dart';
import 'package:dutylink/features/groups/groups_models.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// In-memory stand-in for the server; records every call.
class FakeGroupsApi implements GroupsApi {
  List<GroupSummary> groups = [];
  List<GroupMemberView> memberList = [];
  List<InvitationView> invitations = [];
  List<JoinRequestView> requests = [];
  String? link;
  Object? failWith;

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
  Future<String> joinViaLink(String token) async {
    _record('join:$token');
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
}) => GroupMemberView(
  userId: id,
  displayName: name,
  isAdmin: isAdmin,
  rankTitle: rank,
);

Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  required FakeGroupsApi api,
  List<Override> overrides = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [groupsApiProvider.overrideWithValue(api), ...overrides],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
