/// A community the signed-in user belongs to (row of list_my_communities / get_community).
class CommunitySummary {
  const CommunitySummary({
    required this.id,
    required this.name,
    required this.isAdmin,
    required this.groupCount,
    required this.memberCount,
    this.description,
    this.photoPath,
    this.archived = false,
  });

  final String id;
  final String name;
  final String? description;
  final String? photoPath;
  final bool isAdmin;
  final int groupCount;
  final int memberCount;
  final bool archived;

  factory CommunitySummary.fromJson(Map<String, dynamic> json) =>
      CommunitySummary(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        photoPath: json['photo_url'] as String?,
        isAdmin: json['is_admin'] as bool,
        groupCount: (json['group_count'] as num).toInt(),
        memberCount: (json['member_count'] as num).toInt(),
        archived: json['archived'] as bool? ?? false,
      );
}

/// A group inside a community, visible to every community member (name only, V-3).
class CommunityGroupView {
  const CommunityGroupView({
    required this.id,
    required this.name,
    required this.memberCount,
    required this.adminName,
    required this.isMember,
    this.description,
    this.photoPath,
  });

  final String id;
  final String name;
  final String? description;
  final String? photoPath;
  final int memberCount;
  final String adminName;
  final bool isMember;

  factory CommunityGroupView.fromJson(Map<String, dynamic> json) =>
      CommunityGroupView(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        photoPath: json['photo_url'] as String?,
        memberCount: (json['member_count'] as num).toInt(),
        adminName: json['admin_name'] as String,
        isMember: json['is_member'] as bool,
      );
}

/// A person in the community directory. Never carries a phone number.
class DirectoryEntry {
  const DirectoryEntry({
    required this.userId,
    required this.displayName,
    required this.groupNames,
    required this.isCommunityAdmin,
    this.photoPath,
    this.rankTitle,
  });

  final String userId;
  final String displayName;
  final String? photoPath;
  final String? rankTitle;
  final List<String> groupNames;
  final bool isCommunityAdmin;

  factory DirectoryEntry.fromJson(Map<String, dynamic> json) => DirectoryEntry(
    userId: json['user_id'] as String,
    displayName: json['display_name'] as String,
    photoPath: json['photo_url'] as String?,
    rankTitle: json['rank_title'] as String?,
    groupNames: ((json['group_names'] as List?) ?? const []).cast<String>(),
    isCommunityAdmin: json['is_community_admin'] as bool,
  );
}

class CommunityAdminView {
  const CommunityAdminView({
    required this.userId,
    required this.displayName,
    required this.isCreator,
    this.photoPath,
  });

  final String userId;
  final String displayName;
  final String? photoPath;
  final bool isCreator;

  factory CommunityAdminView.fromJson(Map<String, dynamic> json) =>
      CommunityAdminView(
        userId: json['user_id'] as String,
        displayName: json['display_name'] as String,
        photoPath: json['photo_url'] as String?,
        isCreator: json['is_creator'] as bool,
      );
}

/// A group asking to join (or being invited to join) a community.
class LinkRequestView {
  const LinkRequestView({
    required this.id,
    required this.groupName,
    required this.direction,
    required this.requestedByName,
  });

  final String id;
  final String groupName;
  final String direction;
  final String requestedByName;

  factory LinkRequestView.fromJson(Map<String, dynamic> json) =>
      LinkRequestView(
        id: json['id'] as String,
        groupName: json['group_name'] as String,
        direction: json['direction'] as String,
        requestedByName: json['requested_by_name'] as String,
      );
}

/// "Please be the admin of this group" (row of list_my_admin_assignments()).
class AdminAssignmentView {
  const AdminAssignmentView({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.communityId,
    required this.communityName,
    required this.assignedByName,
  });

  final String id;
  final String groupId;
  final String groupName;
  final String communityId;
  final String communityName;
  final String assignedByName;

  factory AdminAssignmentView.fromJson(Map<String, dynamic> json) =>
      AdminAssignmentView(
        id: json['id'] as String,
        groupId: json['group_id'] as String,
        groupName: json['group_name'] as String,
        communityId: json['community_id'] as String,
        communityName: json['community_name'] as String,
        assignedByName: json['assigned_by_name'] as String,
      );
}

/// A community inviting one of my groups to join it.
class CommunityInviteView {
  const CommunityInviteView({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.communityId,
    required this.communityName,
  });

  final String id;
  final String groupId;
  final String groupName;
  final String communityId;
  final String communityName;

  factory CommunityInviteView.fromJson(Map<String, dynamic> json) =>
      CommunityInviteView(
        id: json['id'] as String,
        groupId: json['group_id'] as String,
        groupName: json['group_name'] as String,
        communityId: json['community_id'] as String,
        communityName: json['community_name'] as String,
      );
}
