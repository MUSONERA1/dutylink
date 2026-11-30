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
    this.communityName,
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
  final String? communityName;

  factory GroupSummary.fromJson(Map<String, dynamic> json) => GroupSummary(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    photoPath: json['photo_url'] as String?,
    timezone: json['timezone'] as String,
    isAdmin: json['is_admin'] as bool,
    memberCount: (json['member_count'] as num).toInt(),
    communityId: json['community_id'] as String?,
    communityName: json['community_name'] as String?,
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
    this.roleName,
    this.qualificationTags = const [],
    this.schedulable = true,
    this.status = 'ACTIVE',
  });

  final String userId;
  final String displayName;
  final String? photoPath;
  final String? about;
  final String? rankTitle;
  final String? roleId;
  final String? roleName;
  final List<String> qualificationTags;
  final bool isAdmin;

  /// False when the admin switched this person off for scheduling.
  final bool schedulable;

  /// ACTIVE, or DISABLED (only managers get to see disabled members).
  final String status;

  bool get isDisabled => status == 'DISABLED';

  factory GroupMemberView.fromJson(Map<String, dynamic> json) =>
      GroupMemberView(
        userId: json['user_id'] as String,
        displayName: json['display_name'] as String,
        photoPath: json['photo_url'] as String?,
        about: json['about'] as String?,
        rankTitle: json['rank_title'] as String?,
        roleId: json['role_id'] as String?,
        roleName: json['role_name'] as String?,
        qualificationTags: ((json['qualification_tags'] as List?) ?? const [])
            .cast<String>(),
        isAdmin: json['is_admin'] as bool,
        schedulable: (json['schedulable'] as bool?) ?? true,
        status: (json['member_status'] as String?) ?? 'ACTIVE',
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
    this.note,
  });

  final String id;
  final String userId;
  final String displayName;
  final String? photoPath;
  final DateTime createdAt;

  /// What the person wrote for the admin when asking.
  final String? note;

  factory JoinRequestView.fromJson(Map<String, dynamic> json) =>
      JoinRequestView(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        displayName: json['display_name'] as String,
        photoPath: json['photo_url'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        note: json['note'] as String?,
      );
}

/// What an invite link opens, shown before asking to join.
class InvitePreview {
  const InvitePreview({
    required this.groupName,
    required this.adminName,
    required this.memberCount,
    this.communityName,
    this.isMember = false,
    this.pending = false,
  });

  factory InvitePreview.fromJson(Map<String, dynamic> j) => InvitePreview(
    groupName: j['group_name'] as String,
    communityName: j['community_name'] as String?,
    adminName: (j['admin_name'] as String?) ?? '',
    memberCount: (j['member_count'] as num?)?.toInt() ?? 0,
    isMember: (j['is_member'] as bool?) ?? false,
    pending: (j['pending'] as bool?) ?? false,
  );

  final String groupName;
  final String? communityName;
  final String adminName;
  final int memberCount;

  /// Already in the group.
  final bool isMember;

  /// Already asked; waiting for the admin.
  final bool pending;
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

/// A leader role of a group (row of list_roles()).
class RoleView {
  const RoleView({
    required this.id,
    required this.name,
    required this.rank,
    required this.permissions,
    this.memberCount = 0,
  });

  final String id;
  final String name;

  /// 1 is the highest rank.
  final int rank;
  final List<String> permissions;
  final int memberCount;

  factory RoleView.fromJson(Map<String, dynamic> json) => RoleView(
    id: json['id'] as String,
    name: json['name'] as String,
    rank: (json['rank'] as num).toInt(),
    permissions: ((json['permissions'] as List?) ?? const []).cast<String>(),
    memberCount: ((json['member_count'] as num?) ?? 0).toInt(),
  );
}

/// Editable group details and rules (restHours etc. live in groups.settings).
class GroupSettings {
  const GroupSettings({
    required this.name,
    required this.timezone,
    this.description,
    this.restHours = 8,
    this.maxShiftsPerDay = 1,
    this.maxShiftsPerWeek = 6,
    this.adminsOnlyChat = false,
  });

  final String name;
  final String? description;
  final String timezone;
  final int restHours;
  final int maxShiftsPerDay;
  final int maxShiftsPerWeek;
  final bool adminsOnlyChat;

  factory GroupSettings.fromJson(Map<String, dynamic> json) {
    final settings = (json['settings'] as Map?)?.cast<String, dynamic>() ?? {};
    return GroupSettings(
      name: json['name'] as String,
      description: json['description'] as String?,
      timezone: json['timezone'] as String,
      restHours: (settings['restHours'] as num?)?.toInt() ?? 8,
      maxShiftsPerDay: (settings['maxShiftsPerDay'] as num?)?.toInt() ?? 1,
      maxShiftsPerWeek: (settings['maxShiftsPerWeek'] as num?)?.toInt() ?? 6,
      adminsOnlyChat: settings['adminsOnlyChat'] as bool? ?? false,
    );
  }
}
