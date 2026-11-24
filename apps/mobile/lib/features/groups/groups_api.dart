import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import 'groups_models.dart';

/// Everything the app does with groups. The server (database functions) decides
/// who may do what; the app only shows or hides buttons.
abstract class GroupsApi {
  Future<List<GroupSummary>> myGroups();
  Future<String> createGroup({
    required String name,
    String? description,
    required String timezone,
  });
  Future<List<GroupMemberView>> members(String groupId);
  Future<int> invite(String groupId, List<String> userIds);
  Future<List<InvitationView>> myInvitations();
  Future<void> respond(String invitationId, {required bool accept});
  Future<String> createInviteLink(String groupId);
  Future<String?> getInviteLink(String groupId);
  Future<void> revokeInviteLink(String groupId);
  Future<String> joinViaLink(String token);
  Future<List<JoinRequestView>> joinRequests(String groupId);
  Future<void> decideJoinRequest(String requestId, {required bool approve});
  Future<void> removeMember(String groupId, String userId);
  Future<void> leave(String groupId);
  Future<void> transferAdmin(String groupId, String userId);
  Future<void> uploadGroupPhoto(String groupId, Uint8List jpegBytes);
  Future<String?> photoUrl(String path);
}

class SupabaseGroupsApi implements GroupsApi {
  SupabaseGroupsApi(this._client);

  final SupabaseClient _client;

  List<Map<String, dynamic>> _rows(dynamic data) =>
      (data as List).cast<Map<String, dynamic>>();

  @override
  Future<List<GroupSummary>> myGroups() async => _rows(
    await _client.rpc('list_my_groups'),
  ).map(GroupSummary.fromJson).toList();

  @override
  Future<String> createGroup({
    required String name,
    String? description,
    required String timezone,
  }) async =>
      await _client.rpc(
            'create_group',
            params: {
              'p_name': name,
              'p_description': description,
              'p_timezone': timezone,
            },
          )
          as String;

  @override
  Future<List<GroupMemberView>> members(String groupId) async => _rows(
    await _client.rpc('list_group_members', params: {'p_group': groupId}),
  ).map(GroupMemberView.fromJson).toList();

  @override
  Future<int> invite(String groupId, List<String> userIds) async =>
      (await _client.rpc(
                'invite_users',
                params: {'p_group': groupId, 'p_user_ids': userIds},
              )
              as num)
          .toInt();

  @override
  Future<List<InvitationView>> myInvitations() async => _rows(
    await _client.rpc('list_my_invitations'),
  ).map(InvitationView.fromJson).toList();

  @override
  Future<void> respond(String invitationId, {required bool accept}) async {
    await _client.rpc(
      'respond_invitation',
      params: {'p_invitation': invitationId, 'p_accept': accept},
    );
  }

  @override
  Future<String> createInviteLink(String groupId) async =>
      await _client.rpc('create_invite_link', params: {'p_group': groupId})
          as String;

  @override
  Future<String?> getInviteLink(String groupId) async =>
      await _client.rpc('get_invite_link', params: {'p_group': groupId})
          as String?;

  @override
  Future<void> revokeInviteLink(String groupId) async {
    await _client.rpc('revoke_invite_link', params: {'p_group': groupId});
  }

  @override
  Future<String> joinViaLink(String token) async =>
      await _client.rpc('join_via_link', params: {'p_token': token}) as String;

  @override
  Future<List<JoinRequestView>> joinRequests(String groupId) async => _rows(
    await _client.rpc('list_join_requests', params: {'p_group': groupId}),
  ).map(JoinRequestView.fromJson).toList();

  @override
  Future<void> decideJoinRequest(
    String requestId, {
    required bool approve,
  }) async {
    await _client.rpc(
      'decide_join_request',
      params: {'p_request': requestId, 'p_approve': approve},
    );
  }

  @override
  Future<void> removeMember(String groupId, String userId) async {
    await _client.rpc(
      'remove_member',
      params: {'p_group': groupId, 'p_user': userId},
    );
  }

  @override
  Future<void> leave(String groupId) async {
    await _client.rpc('leave_group', params: {'p_group': groupId});
  }

  @override
  Future<void> transferAdmin(String groupId, String userId) async {
    await _client.rpc(
      'transfer_admin',
      params: {'p_group': groupId, 'p_new_admin': userId},
    );
  }

  @override
  Future<void> uploadGroupPhoto(String groupId, Uint8List jpegBytes) async {
    final path = '$groupId/photo.jpg';
    await _client.storage
        .from('group-photos')
        .uploadBinary(
          path,
          jpegBytes,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
          ),
        );
    await _client.rpc(
      'update_group',
      params: {'p_group': groupId, 'p_photo_path': path},
    );
  }

  @override
  Future<String?> photoUrl(String path) async {
    try {
      return await _client.storage
          .from('group-photos')
          .createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }
}

final groupsApiProvider = Provider<GroupsApi>(
  (ref) => SupabaseGroupsApi(ref.watch(supabaseClientProvider)),
);

final myGroupsProvider = FutureProvider.autoDispose<List<GroupSummary>>(
  (ref) => ref.watch(groupsApiProvider).myGroups(),
);

final groupMembersProvider = FutureProvider.autoDispose
    .family<List<GroupMemberView>, String>(
      (ref, groupId) => ref.watch(groupsApiProvider).members(groupId),
    );

final myInvitationsProvider = FutureProvider.autoDispose<List<InvitationView>>(
  (ref) => ref.watch(groupsApiProvider).myInvitations(),
);

final joinRequestsProvider = FutureProvider.autoDispose
    .family<List<JoinRequestView>, String>(
      (ref, groupId) => ref.watch(groupsApiProvider).joinRequests(groupId),
    );

final inviteLinkProvider = FutureProvider.autoDispose.family<String?, String>(
  (ref, groupId) => ref.watch(groupsApiProvider).getInviteLink(groupId),
);

final groupPhotoUrlProvider = FutureProvider.autoDispose
    .family<String?, String?>((ref, path) async {
      if (path == null) return null;
      return ref.watch(groupsApiProvider).photoUrl(path);
    });
