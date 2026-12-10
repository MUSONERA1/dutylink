import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import 'groups_models.dart';
import 'permissions.dart';
import '../../core/pictures.dart';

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

  /// What the link opens (group, community, admin), shown before asking.
  Future<InvitePreview> previewInviteLink(String token);

  /// Asks to join with the link; the admin accepts the request first.
  Future<String> joinViaLink(String token, {String? note});
  Future<List<JoinRequestView>> joinRequests(String groupId);
  Future<void> decideJoinRequest(String requestId, {required bool approve});
  Future<void> removeMember(String groupId, String userId);
  Future<void> leave(String groupId);
  Future<void> transferAdmin(String groupId, String userId);
  Future<void> uploadGroupPhoto(String groupId, Uint8List jpegBytes);
  Future<String?> photoUrl(String path);

  // Phase 3: roles, permissions, ranks and settings.
  Future<Set<String>> myPermissions(String groupId);
  Future<List<RoleView>> roles(String groupId);
  Future<String> createRole(
    String groupId, {
    required String name,
    required int rank,
    required List<String> permissions,
  });
  Future<void> updateRole(
    String roleId, {
    required String name,
    required int rank,
    required List<String> permissions,
  });
  Future<void> deleteRole(String roleId);
  Future<void> assignRole(String groupId, String userId, String? roleId);
  Future<void> setMemberDetails(
    String groupId,
    String userId, {
    String? rankTitle,
    List<String> tags = const [],
  });
  Future<GroupSettings> groupSettings(String groupId);
  Future<void> updateGroup(
    String groupId, {
    String? name,
    String? description,
    String? timezone,
    Map<String, Object>? settings,
  });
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
  Future<InvitePreview> previewInviteLink(String token) async =>
      InvitePreview.fromJson(
        (await _client.rpc('preview_invite_link', params: {'p_token': token})
                as Map)
            .cast<String, dynamic>(),
      );

  @override
  Future<String> joinViaLink(String token, {String? note}) async =>
      await _client.rpc(
            'join_via_link',
            params: {'p_token': token, 'p_note': note},
          )
          as String;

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
      return PictureStore.instance.offlineUrl('group-photos', path);
    }
  }

  @override
  Future<Set<String>> myPermissions(String groupId) async =>
      ((await _client.rpc('my_permissions', params: {'p_group': groupId}))
              as List)
          .cast<String>()
          .toSet();

  @override
  Future<List<RoleView>> roles(String groupId) async => _rows(
    await _client.rpc('list_roles', params: {'p_group': groupId}),
  ).map(RoleView.fromJson).toList();

  @override
  Future<String> createRole(
    String groupId, {
    required String name,
    required int rank,
    required List<String> permissions,
  }) async =>
      await _client.rpc(
            'create_role',
            params: {
              'p_group': groupId,
              'p_name': name,
              'p_rank': rank,
              'p_permissions': permissions,
            },
          )
          as String;

  @override
  Future<void> updateRole(
    String roleId, {
    required String name,
    required int rank,
    required List<String> permissions,
  }) async {
    await _client.rpc(
      'update_role',
      params: {
        'p_role': roleId,
        'p_name': name,
        'p_rank': rank,
        'p_permissions': permissions,
      },
    );
  }

  @override
  Future<void> deleteRole(String roleId) async {
    await _client.rpc('delete_role', params: {'p_role': roleId});
  }

  @override
  Future<void> assignRole(String groupId, String userId, String? roleId) async {
    await _client.rpc(
      'assign_role',
      params: {'p_group': groupId, 'p_user': userId, 'p_role': roleId},
    );
  }

  @override
  Future<void> setMemberDetails(
    String groupId,
    String userId, {
    String? rankTitle,
    List<String> tags = const [],
  }) async {
    await _client.rpc(
      'set_member_details',
      params: {
        'p_group': groupId,
        'p_user': userId,
        'p_rank_title': rankTitle,
        'p_tags': tags,
      },
    );
  }

  @override
  Future<GroupSettings> groupSettings(String groupId) async {
    final row = await _client
        .from('groups')
        .select('name, description, timezone, settings')
        .eq('id', groupId)
        .single();
    return GroupSettings.fromJson(row);
  }

  @override
  Future<void> updateGroup(
    String groupId, {
    String? name,
    String? description,
    String? timezone,
    Map<String, Object>? settings,
  }) async {
    await _client.rpc(
      'update_group',
      params: {
        'p_group': groupId,
        'p_name': name,
        'p_description': description,
        'p_timezone': timezone,
        'p_settings': settings,
      },
    );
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

final permissionsProvider = FutureProvider.autoDispose
    .family<GroupPermissions, String>((ref, groupId) async {
      final granted = await ref.watch(groupsApiProvider).myPermissions(groupId);
      return GroupPermissions(granted);
    });

final rolesProvider = FutureProvider.autoDispose.family<List<RoleView>, String>(
  (ref, groupId) => ref.watch(groupsApiProvider).roles(groupId),
);

final groupSettingsProvider = FutureProvider.autoDispose
    .family<GroupSettings, String>(
      (ref, groupId) => ref.watch(groupsApiProvider).groupSettings(groupId),
    );
