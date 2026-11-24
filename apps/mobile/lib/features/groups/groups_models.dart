/// A group the signed-in user belongs to (row of list_my_groups()).
class GroupSummary {
  const GroupSummary({
    required this.id,
    required this.name,
    required this.timezone,
    required this.isAdmin,
    required this.memberCount,
    this.description,
    this.photoPath,
    this.communityId,
  });

  final String id;
  final String name;
  final String? description;

  /// Path in the private "group-photos" bucket, not a URL.
  final String? photoPath;
  final String timezone;
  final bool isAdmin;
  final int memberCount;
  final String? communityId;

  factory GroupSummary.fromJson(Map<String, dynamic> json) => GroupSummary(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    photoPath: json['photo_url'] as String?,
    timezone: json['timezone'] as String,
    isAdmin: json['is_admin'] as bool,
    memberCount: (json['member_count'] as num).toInt(),
    communityId: json['community_id'] as String?,
  );
}

/// A member of a group. Never carries a phone number.
class GroupMemberView {
  const GroupMemberView({
    required this.userId,
    required this.displayName,
    required this.isAdmin,
    this.photoPath,
    this.about,
    this.rankTitle,
    this.roleId,
  });

  final String userId;
  final String displayName;
  final String? photoPath;
  final String? about;
  final String? rankTitle;
  final String? roleId;
  final bool isAdmin;

  factory GroupMemberView.fromJson(Map<String, dynamic> json) =>
      GroupMemberView(
        userId: json['user_id'] as String,
        displayName: json['display_name'] as String,
        photoPath: json['photo_url'] as String?,
        about: json['about'] as String?,
        rankTitle: json['rank_title'] as String?,
        roleId: json['role_id'] as String?,
        isAdmin: json['is_admin'] as bool,
      );
}

class InvitationView {
  const InvitationView({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.invitedByName,
    required this.expiresAt,
    this.groupPhotoPath,
  });

  final String id;
  final String groupId;
  final String groupName;
  final String? groupPhotoPath;
  final String invitedByName;
  final DateTime expiresAt;

  factory InvitationView.fromJson(Map<String, dynamic> json) => InvitationView(
    id: json['id'] as String,
    groupId: json['group_id'] as String,
    groupName: json['group_name'] as String,
    groupPhotoPath: json['group_photo_url'] as String?,
    invitedByName: json['invited_by_name'] as String,
    expiresAt: DateTime.parse(json['expires_at'] as String),
  );
}

class JoinRequestView {
  const JoinRequestView({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.createdAt,
    this.photoPath,
  });

  final String id;
  final String userId;
  final String displayName;
  final String? photoPath;
  final DateTime createdAt;

  factory JoinRequestView.fromJson(Map<String, dynamic> json) =>
      JoinRequestView(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        displayName: json['display_name'] as String,
        photoPath: json['photo_url'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

/// Pulls the token out of a pasted invite link (`dutylink:///join/TOKEN`)
/// or accepts a bare token. Returns null when nothing usable is found.
String? parseInviteToken(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  final match = RegExp(r'join/([A-Za-z0-9]+)').firstMatch(text);
  final token = match?.group(1) ?? text;
  return RegExp(r'^[A-Za-z0-9]{16,}$').hasMatch(token) ? token : null;
}

/// The link shown in the QR code and shared with people.
String inviteLinkFor(String token) => 'dutylink:///join/$token';
