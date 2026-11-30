import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../groups/permissions.dart';

/// One row of the group menu: a section title or an action. Every action of a group has ONE home:
/// the five main places are in the links bar over the chat, everything else is here in the menu
/// (in sections), and the group info page only informs.
class GroupMenuEntry {
  const GroupMenuEntry.section(this.label)
    : icon = null,
      path = null,
      key = '',
      badge = null;

  const GroupMenuEntry.action({
    required this.icon,
    required this.label,
    required this.path,
    required this.key,
    this.badge,
  });

  final IconData? icon;
  final String label;
  final String? path;
  final String key;

  /// Which count to show on the row: 'join' (people asking to join) or 'requests' (sick and break).
  final String? badge;

  bool get isSection => path == null;
}

/// Who shows the group's QR code or invite link and accepts the people who use it: in a group of a
/// community only its admin; elsewhere also the leaders who manage members.
bool canHandleJoin({
  required bool isAdmin,
  required bool inCommunity,
  required bool Function(String permission) can,
}) => inCommunity ? isAdmin : can(GroupPermission.manageMembers);

/// What the group menu shows, for what this person may do. The links bar over the chat already has
/// Members, Schedules, Create schedule, Tasks and Settings, so they are not repeated here.
/// [confirmsRequests]: this person was chosen to confirm a kind of request and has some waiting.
List<GroupMenuEntry> groupMenuEntries(
  AppLocalizations l10n, {
  required String groupId,
  required bool Function(String permission) can,
  required bool inCommunity,
  required String? myId,
  bool confirmsRequests = false,
  bool isAdmin = false,
}) {
  final handlesJoin = canHandleJoin(
    isAdmin: isAdmin,
    inCommunity: inCommunity,
    can: can,
  );
  final people = [
    GroupMenuEntry.action(
      icon: Icons.info_outline,
      label: l10n.groupInfoTitle,
      path: '/groups/$groupId',
      key: 'menu-info',
    ),
    if (can(GroupPermission.manageMembers))
      GroupMenuEntry.action(
        icon: Icons.person_add_alt_1,
        label: l10n.menuAddPeople,
        path: '/groups/$groupId/invite',
        key: 'menu-add-member',
      ),
    if (handlesJoin)
      GroupMenuEntry.action(
        icon: Icons.qr_code_2,
        label: l10n.menuInviteLink,
        path: '/groups/$groupId/invite-link',
        key: 'menu-invite-link',
      ),
    if (handlesJoin)
      GroupMenuEntry.action(
        icon: Icons.how_to_reg_outlined,
        label: l10n.menuJoinRequests,
        path: '/groups/$groupId/requests',
        key: 'menu-requests',
        badge: 'join',
      ),
  ];
  final work = [
    GroupMenuEntry.action(
      icon: Icons.campaign_outlined,
      label: l10n.groupAnnouncementsTitle,
      path: '/groups/$groupId/announcements',
      key: 'menu-announcements',
    ),
    if (can(GroupPermission.manageDuties))
      GroupMenuEntry.action(
        icon: Icons.assignment_outlined,
        label: l10n.menuDuties,
        path: '/groups/$groupId/duties',
        key: 'menu-duties',
      ),
    GroupMenuEntry.action(
      icon: Icons.swap_horiz,
      label: l10n.menuSwaps,
      path: '/groups/$groupId/swaps',
      key: 'menu-swaps',
    ),
    GroupMenuEntry.action(
      icon: Icons.table_chart_outlined,
      label: l10n.menuWeekTables,
      path: '/groups/$groupId/tables',
      key: 'menu-tables',
    ),
    if (can(GroupPermission.handleRequests) || confirmsRequests)
      GroupMenuEntry.action(
        icon: Icons.inbox_outlined,
        label: l10n.menuRequests,
        path: '/groups/$groupId/handle-requests',
        key: 'menu-handle-requests',
        badge: 'requests',
      ),
    if (can(GroupPermission.viewStats))
      GroupMenuEntry.action(
        icon: Icons.bar_chart,
        label: l10n.menuStats,
        path: '/groups/$groupId/stats',
        key: 'menu-stats',
      ),
    if (can(GroupPermission.jointSchedule) && inCommunity)
      GroupMenuEntry.action(
        icon: Icons.handshake_outlined,
        label: l10n.menuJoinCode,
        path: '/groups/$groupId/join-code',
        key: 'menu-join-code',
      ),
  ];
  final me = [
    GroupMenuEntry.action(
      icon: Icons.health_and_safety_outlined,
      label: l10n.menuMyAvailability,
      path: '/groups/$groupId/my-status',
      key: 'menu-status',
    ),
    GroupMenuEntry.action(
      icon: Icons.query_stats,
      label: l10n.menuMyStats,
      path: '/groups/$groupId/stats/${myId ?? ''}',
      key: 'menu-my-stats',
    ),
  ];
  return [
    GroupMenuEntry.section(l10n.menuSectionPeople),
    ...people,
    GroupMenuEntry.section(l10n.menuSectionWork),
    ...work,
    GroupMenuEntry.section(l10n.menuSectionMe),
    ...me,
    GroupMenuEntry.action(
      icon: Icons.group_add,
      label: l10n.menuNewGroup,
      path: '/groups/new',
      key: 'menu-new-group',
    ),
  ];
}
