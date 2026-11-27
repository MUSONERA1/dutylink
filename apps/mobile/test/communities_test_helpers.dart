import 'package:dutylink/features/communities/communities_api.dart';
import 'package:dutylink/features/communities/communities_models.dart';

/// In-memory stand-in for the community server calls; records every call.
class FakeCommunitiesApi implements CommunitiesApi {
  List<CommunitySummary> communities = [];
  CommunityOverview? overviewValue;
  List<CommunitySchedule> scheduleList = [];
  CommunitySummary? communityValue;
  List<CommunityGroupView> groupList = [];
  List<DirectoryEntry> directoryList = [];
  List<CommunityAdminView> adminList = [];
  List<LinkRequestView> requests = [];
  List<AdminAssignmentView> assignments = [];
  List<CommunityInviteView> invites = [];
  String? code;
  Object? failWith;

  final calls = <String>[];

  void _record(String call) {
    calls.add(call);
    if (failWith != null) throw failWith!;
  }

  @override
  Future<List<CommunitySummary>> myCommunities() async => communities;

  @override
  Future<CommunityOverview> overview(String communityId) async =>
      overviewValue ??
      const CommunityOverview(
        groups: [],
        totals: (
          groups: 0,
          members: 0,
          required: 0,
          filled: 0,
          openPlaces: 0,
          away: 0,
          needsReplacement: 0,
        ),
      );

  @override
  Future<List<CommunitySchedule>> schedules(String communityId) async =>
      scheduleList;

  @override
  Future<CommunitySummary> community(String communityId) async =>
      communityValue ?? communities.first;

  @override
  Future<String> createCommunity({
    required String name,
    String? description,
  }) async {
    _record('createCommunity:$name');
    return 'new-community';
  }

  @override
  Future<void> updateCommunity(
    String communityId, {
    String? name,
    String? description,
  }) async => _record('updateCommunity:$name:$description');

  @override
  Future<void> archiveCommunity(String communityId) async =>
      _record('archive:$communityId');

  @override
  Future<List<CommunityGroupView>> groups(String communityId) async =>
      groupList;

  @override
  Future<List<DirectoryEntry>> directory(
    String communityId, {
    String? search,
  }) async {
    if (search != null) calls.add('search:$search');
    return directoryList
        .where(
          (d) =>
              search == null ||
              d.displayName.toLowerCase().contains(search.toLowerCase()),
        )
        .toList();
  }

  @override
  Future<List<CommunityAdminView>> admins(String communityId) async =>
      adminList;

  @override
  Future<void> addAdmin(String communityId, String userId) async =>
      _record('addAdmin:$userId');

  @override
  Future<void> removeAdmin(String communityId, String userId) async =>
      _record('removeAdmin:$userId');

  @override
  Future<String> createGroup(
    String communityId, {
    required String name,
    String? description,
    required String timezone,
    String? adminUserId,
  }) async {
    _record('createGroup:$name:$timezone:$adminUserId');
    return 'new-group';
  }

  @override
  Future<void> setGroupAdmin(
    String communityId,
    String groupId,
    String userId,
  ) async => _record('setGroupAdmin:$groupId:$userId');

  @override
  Future<void> removeGroup(String communityId, String groupId) async =>
      _record('removeGroup:$groupId');

  @override
  Future<void> leaveCommunity(String groupId) async =>
      _record('leaveCommunity:$groupId');

  @override
  Future<String?> communityCode(String communityId) async => code;

  @override
  Future<String> createCommunityCode(String communityId) async {
    _record('createCode');
    return code = 'jcNEWCODE0123456789';
  }

  @override
  Future<void> revokeCommunityCode(String communityId) async {
    _record('revokeCode');
    code = null;
  }

  @override
  Future<void> requestToJoin(String groupId, String code) async =>
      _record('requestToJoin:$groupId:$code');

  @override
  Future<void> inviteGroup(String communityId, String groupCode) async =>
      _record('inviteGroup:$groupCode');

  @override
  Future<List<LinkRequestView>> linkRequests(String communityId) async =>
      requests;

  @override
  Future<void> decideLinkRequest(
    String linkId, {
    required bool approve,
  }) async => _record('decideLink:$linkId:$approve');

  @override
  Future<List<AdminAssignmentView>> myAssignments() async => assignments;

  @override
  Future<void> respondAssignment(
    String assignmentId, {
    required bool accept,
  }) async => _record('respondAssignment:$assignmentId:$accept');

  @override
  Future<List<CommunityInviteView>> myCommunityInvites() async => invites;

  @override
  Future<void> respondCommunityInvite(
    String linkId, {
    required bool accept,
  }) async => _record('respondInvite:$linkId:$accept');
}

CommunitySummary makeCommunity({
  String id = 'c1',
  String name = 'Kigali Police',
  bool isAdmin = true,
  int groupCount = 2,
  int memberCount = 5,
  bool archived = false,
}) => CommunitySummary(
  id: id,
  name: name,
  description: 'Demo organisation',
  isAdmin: isAdmin,
  groupCount: groupCount,
  memberCount: memberCount,
  archived: archived,
);
