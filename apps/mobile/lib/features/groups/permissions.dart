import '../../l10n/app_localizations.dart';

/// The responsibilities a leader role can hold (guide 4.3). The server enforces
/// them; the app only uses them to show or hide buttons.
class GroupPermission {
  static const manageMembers = 'MANAGE_MEMBERS';
  static const manageRoles = 'MANAGE_ROLES';
  static const manageDuties = 'MANAGE_DUTIES';
  static const schedule = 'SCHEDULE';
  static const manageTasks = 'MANAGE_TASKS';
  static const handleRequests = 'HANDLE_REQUESTS';
  static const viewStats = 'VIEW_STATS';
  static const jointSchedule = 'JOINT_SCHEDULE';
  static const manageGroupSettings = 'MANAGE_GROUP_SETTINGS';

  /// Make and fill tables. Not a role responsibility: the admin has it and can give it to a member.
  static const manageTables = 'MANAGE_TABLES';

  /// What a leader role can hold, in the order shown in the role editor.
  static const all = <String>[
    manageMembers,
    manageRoles,
    manageDuties,
    schedule,
    manageTasks,
    handleRequests,
    viewStats,
    jointSchedule,
    manageGroupSettings,
  ];
}

/// What the signed-in user may do in one group.
class GroupPermissions {
  const GroupPermissions(this.granted);

  final Set<String> granted;

  bool can(String permission) => granted.contains(permission);

  bool get canManageMembers => can(GroupPermission.manageMembers);
  bool get canManageRoles => can(GroupPermission.manageRoles);
  bool get canManageSettings => can(GroupPermission.manageGroupSettings);
}

/// Plain-language wording for a permission ("Can build and share schedules").
String permissionLabel(AppLocalizations l10n, String permission) {
  switch (permission) {
    case GroupPermission.manageMembers:
      return l10n.permManageMembers;
    case GroupPermission.manageRoles:
      return l10n.permManageRoles;
    case GroupPermission.manageDuties:
      return l10n.permManageDuties;
    case GroupPermission.schedule:
      return l10n.permSchedule;
    case GroupPermission.manageTasks:
      return l10n.permManageTasks;
    case GroupPermission.handleRequests:
      return l10n.permHandleRequests;
    case GroupPermission.viewStats:
      return l10n.permViewStats;
    case GroupPermission.jointSchedule:
      return l10n.permJointSchedule;
    case GroupPermission.manageGroupSettings:
      return l10n.permManageGroupSettings;
    case GroupPermission.manageTables:
      return l10n.permManageTables;
  }
  return permission;
}
