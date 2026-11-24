import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import 'communities_models.dart';

/// Everything the app does with communities. The database decides who may do what
/// (community members see the community, outsiders get "not found"); the app only
/// shows or hides buttons.
abstract class CommunitiesApi {
  Future<List<CommunitySummary>> myCommunities();
  Future<CommunitySummary> community(String communityId);
  Future<String> createCommunity({required String name, String? description});
  Future<void> updateCommunity(
    String communityId, {
    String? name,
    String? description,
  });
  Future<void> archiveCommunity(String communityId);
  Future<List<CommunityGroupView>> groups(String communityId);
  Future<List<DirectoryEntry>> directory(String communityId, {String? search});
  Future<List<CommunityAdminView>> admins(String communityId);
  Future<void> addAdmin(String communityId, String userId);
  Future<void> removeAdmin(String communityId, String userId);
  Future<String> createGroup(
    String communityId, {
    required String name,
    String? description,
    required String timezone,
    String? adminUserId,
  });
  Future<void> setGroupAdmin(String communityId, String groupId, String userId);
  Future<void> removeGroup(String communityId, String groupId);
  Future<void> leaveCommunity(String groupId);

  // Linking existing groups.
  Future<String?> communityCode(String communityId);
  Future<String> createCommunityCode(String communityId);
  Future<void> revokeCommunityCode(String communityId);
  Future<void> requestToJoin(String groupId, String code);
  Future<void> inviteGroup(String communityId, String groupCode);
  Future<List<LinkRequestView>> linkRequests(String communityId);
  Future<void> decideLinkRequest(String linkId, {required bool approve});

  // My own inboxes.
  Future<List<AdminAssignmentView>> myAssignments();
  Future<void> respondAssignment(String assignmentId, {required bool accept});
  Future<List<CommunityInviteView>> myCommunityInvites();
  Future<void> respondCommunityInvite(String linkId, {required bool accept});
}

class SupabaseCommunitiesApi implements CommunitiesApi {
  SupabaseCommunitiesApi(this._client);

  final SupabaseClient _client;

  List<Map<String, dynamic>> _rows(dynamic data) =>
      (data as List).cast<Map<String, dynamic>>();

  Future<dynamic> _rpc(String fn, [Map<String, dynamic>? params]) =>
      _client.rpc(fn, params: params);

  @override
  Future<List<CommunitySummary>> myCommunities() async => _rows(
    await _rpc('list_my_communities'),
  ).map(CommunitySummary.fromJson).toList();

  @override
  Future<CommunitySummary> community(String communityId) async =>
      CommunitySummary.fromJson(
        _rows(await _rpc('get_community', {'p_community': communityId})).first,
      );

  @override
  Future<String> createCommunity({
    required String name,
    String? description,
  }) async =>
      await _rpc('create_community', {
            'p_name': name,
            'p_description': description,
          })
          as String;

  @override
  Future<void> updateCommunity(
    String communityId, {
    String? name,
    String? description,
  }) async {
    await _rpc('update_community', {
      'p_community': communityId,
      'p_name': name,
      'p_description': description,
    });
  }

  @override
  Future<void> archiveCommunity(String communityId) async {
    await _rpc('archive_community', {'p_community': communityId});
  }

  @override
  Future<List<CommunityGroupView>> groups(String communityId) async => _rows(
    await _rpc('list_community_groups', {'p_community': communityId}),
  ).map(CommunityGroupView.fromJson).toList();

  @override
  Future<List<DirectoryEntry>> directory(
    String communityId, {
    String? search,
  }) async => _rows(
    await _rpc('community_directory', {
      'p_community': communityId,
      'p_search': search,
    }),
  ).map(DirectoryEntry.fromJson).toList();

  @override
  Future<List<CommunityAdminView>> admins(String communityId) async => _rows(
    await _rpc('list_community_admins', {'p_community': communityId}),
  ).map(CommunityAdminView.fromJson).toList();

  @override
  Future<void> addAdmin(String communityId, String userId) async {
    await _rpc('add_community_admin', {
      'p_community': communityId,
      'p_user': userId,
    });
  }

  @override
  Future<void> removeAdmin(String communityId, String userId) async {
    await _rpc('remove_community_admin', {
      'p_community': communityId,
      'p_user': userId,
    });
  }

  @override
  Future<String> createGroup(
    String communityId, {
    required String name,
    String? description,
    required String timezone,
    String? adminUserId,
  }) async =>
      await _rpc('create_group_in_community', {
            'p_community': communityId,
            'p_name': name,
            'p_description': description,
            'p_timezone': timezone,
            'p_admin': adminUserId,
          })
          as String;

  @override
  Future<void> setGroupAdmin(
    String communityId,
    String groupId,
    String userId,
  ) async {
    await _rpc('set_group_admin', {
      'p_community': communityId,
      'p_group': groupId,
      'p_user': userId,
    });
  }

  @override
  Future<void> removeGroup(String communityId, String groupId) async {
    await _rpc('remove_group_from_community', {
      'p_community': communityId,
      'p_group': groupId,
    });
  }

  @override
  Future<void> leaveCommunity(String groupId) async {
    await _rpc('leave_community', {'p_group': groupId});
  }

  @override
  Future<String?> communityCode(String communityId) async =>
      await _rpc('get_community_code', {'p_community': communityId}) as String?;

  @override
  Future<String> createCommunityCode(String communityId) async =>
      await _rpc('create_community_code', {'p_community': communityId})
          as String;

  @override
  Future<void> revokeCommunityCode(String communityId) async {
    await _rpc('revoke_community_code', {'p_community': communityId});
  }

  @override
  Future<void> requestToJoin(String groupId, String code) async {
    await _rpc('request_to_join_community', {
      'p_group': groupId,
      'p_token': code,
    });
  }

  @override
  Future<void> inviteGroup(String communityId, String groupCode) async {
    await _rpc('invite_group_to_community', {
      'p_community': communityId,
      'p_group_token': groupCode,
    });
  }

  @override
  Future<List<LinkRequestView>> linkRequests(String communityId) async => _rows(
    await _rpc('list_link_requests', {'p_community': communityId}),
  ).map(LinkRequestView.fromJson).toList();

  @override
  Future<void> decideLinkRequest(String linkId, {required bool approve}) async {
    await _rpc('decide_link_request', {'p_link': linkId, 'p_approve': approve});
  }

  @override
  Future<List<AdminAssignmentView>> myAssignments() async => _rows(
    await _rpc('list_my_admin_assignments'),
  ).map(AdminAssignmentView.fromJson).toList();

  @override
  Future<void> respondAssignment(
    String assignmentId, {
    required bool accept,
  }) async {
    await _rpc('respond_admin_assignment', {
      'p_assignment': assignmentId,
      'p_accept': accept,
    });
  }

  @override
  Future<List<CommunityInviteView>> myCommunityInvites() async => _rows(
    await _rpc('list_my_community_invites'),
  ).map(CommunityInviteView.fromJson).toList();

  @override
  Future<void> respondCommunityInvite(
    String linkId, {
    required bool accept,
  }) async {
    await _rpc('respond_community_invite', {
      'p_link': linkId,
      'p_accept': accept,
    });
  }
}

final communitiesApiProvider = Provider<CommunitiesApi>(
  (ref) => SupabaseCommunitiesApi(ref.watch(supabaseClientProvider)),
);

final myCommunitiesProvider =
    FutureProvider.autoDispose<List<CommunitySummary>>(
      (ref) => ref.watch(communitiesApiProvider).myCommunities(),
    );

final communityProvider = FutureProvider.autoDispose
    .family<CommunitySummary, String>(
      (ref, id) => ref.watch(communitiesApiProvider).community(id),
    );

final communityGroupsProvider = FutureProvider.autoDispose
    .family<List<CommunityGroupView>, String>(
      (ref, id) => ref.watch(communitiesApiProvider).groups(id),
    );

/// Directory entries for (communityId, search text).
final directoryProvider = FutureProvider.autoDispose
    .family<List<DirectoryEntry>, (String, String)>(
      (ref, key) => ref
          .watch(communitiesApiProvider)
          .directory(key.$1, search: key.$2.isEmpty ? null : key.$2),
    );

final communityAdminsProvider = FutureProvider.autoDispose
    .family<List<CommunityAdminView>, String>(
      (ref, id) => ref.watch(communitiesApiProvider).admins(id),
    );

final linkRequestsProvider = FutureProvider.autoDispose
    .family<List<LinkRequestView>, String>(
      (ref, id) => ref.watch(communitiesApiProvider).linkRequests(id),
    );

final communityCodeProvider = FutureProvider.autoDispose
    .family<String?, String>(
      (ref, id) => ref.watch(communitiesApiProvider).communityCode(id),
    );

final myAssignmentsProvider =
    FutureProvider.autoDispose<List<AdminAssignmentView>>(
      (ref) => ref.watch(communitiesApiProvider).myAssignments(),
    );

final myCommunityInvitesProvider =
    FutureProvider.autoDispose<List<CommunityInviteView>>(
      (ref) => ref.watch(communitiesApiProvider).myCommunityInvites(),
    );
