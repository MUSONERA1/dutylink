import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import 'communities_models.dart';

/// Everything the app does with communities. The database decides who may do what
/// (community members see the community, outsiders get "not found"); the app only
/// shows or hides buttons.
/// One group of the community today: places required and filled, people away.
class GroupCoverage {
  const GroupCoverage({
    required this.id,
    required this.name,
    required this.adminName,
    required this.members,
    required this.required,
    required this.filled,
    required this.openPlaces,
    required this.away,
    required this.needsReplacement,
    required this.schedulesToday,
  });

  factory GroupCoverage.fromJson(Map<String, dynamic> j) => GroupCoverage(
    id: j['id'] as String,
    name: j['name'] as String,
    adminName: (j['admin_name'] as String?) ?? '',
    members: (j['members'] as num).toInt(),
    required: (j['required'] as num).toInt(),
    filled: (j['filled'] as num).toInt(),
    openPlaces: (j['open_places'] as num).toInt(),
    away: (j['away'] as num).toInt(),
    needsReplacement: (j['needs_replacement'] as num).toInt(),
    schedulesToday: (j['schedules_today'] as num).toInt(),
  );

  final String id;
  final String name;
  final String adminName;
  final int members;
  final int required;
  final int filled;
  final int openPlaces;
  final int away;
  final int needsReplacement;
  final int schedulesToday;

  /// 0..1; a group with no places today counts as fully covered.
  double get coverage => required == 0 ? 1 : filled / required;
  bool get hasIssues => openPlaces > 0 || away > 0 || needsReplacement > 0;
}

/// The community at a glance for its admin: totals and every group.
class CommunityOverview {
  const CommunityOverview({required this.groups, required this.totals});

  factory CommunityOverview.fromJson(Map<String, dynamic> j) {
    final t = (j['totals'] as Map).cast<String, dynamic>();
    int n(String k) => (t[k] as num?)?.toInt() ?? 0;
    return CommunityOverview(
      groups: ((j['groups'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(GroupCoverage.fromJson)
          .toList(),
      totals: (
        groups: n('groups'),
        members: n('members'),
        required: n('required'),
        filled: n('filled'),
        openPlaces: n('open_places'),
        away: n('away'),
        needsReplacement: n('needs_replacement'),
      ),
    );
  }

  final List<GroupCoverage> groups;
  final ({
    int groups,
    int members,
    int required,
    int filled,
    int openPlaces,
    int away,
    int needsReplacement,
  })
  totals;

  double get coverage =>
      totals.required == 0 ? 1 : totals.filled / totals.required;
}

/// A shared schedule of a group of the community (read-only for the community admin).
class CommunitySchedule {
  const CommunitySchedule({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.slotCount,
    required this.filledCount,
  });

  factory CommunitySchedule.fromJson(Map<String, dynamic> j) =>
      CommunitySchedule(
        id: j['id'] as String,
        groupId: j['group_id'] as String,
        groupName: j['group_name'] as String,
        name: j['name'] as String,
        startDate: DateTime.parse(j['start_date'] as String),
        endDate: DateTime.parse(j['end_date'] as String),
        slotCount: (j['slot_count'] as num).toInt(),
        filledCount: (j['filled_count'] as num).toInt(),
      );

  final String id;
  final String groupId;
  final String groupName;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final int slotCount;
  final int filledCount;
}

abstract class CommunitiesApi {
  Future<CommunityOverview> overview(String communityId);
  Future<List<CommunitySchedule>> schedules(String communityId);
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
  Future<CommunityOverview> overview(String communityId) async =>
      CommunityOverview.fromJson(
        (await _rpc('community_overview', {'p_community': communityId}) as Map)
            .cast<String, dynamic>(),
      );

  @override
  Future<List<CommunitySchedule>> schedules(String communityId) async => _rows(
    await _rpc('list_community_schedules', {'p_community': communityId}),
  ).map(CommunitySchedule.fromJson).toList();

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

final communityOverviewProvider = FutureProvider.autoDispose
    .family<CommunityOverview, String>(
      (ref, id) => ref.watch(communitiesApiProvider).overview(id),
    );

final communitySchedulesProvider = FutureProvider.autoDispose
    .family<List<CommunitySchedule>, String>(
      (ref, id) => ref.watch(communitiesApiProvider).schedules(id),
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
