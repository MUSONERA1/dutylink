import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'groups_api.dart';
import 'permissions.dart';

/// The links bar under the title of a group: Members, View schedule, Scheduling, Task and
/// Settings. Scheduling and Settings only show for people who may use them. Scrolls sideways
/// when the phone is narrow.
class GroupTopNav extends ConsumerWidget implements PreferredSizeWidget {
  const GroupTopNav({super.key, required this.groupId});

  final String groupId;

  @override
  Size get preferredSize => const Size.fromHeight(52);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    bool can(String p) => perms?.can(p) ?? false;

    final items = <(String, IconData, String, String)>[
      (
        'nav-members',
        Icons.people_outline,
        l10n.navMembers,
        '/groups/$groupId/members',
      ),
      (
        'nav-schedule',
        Icons.event_note_outlined,
        l10n.tileViewSchedule,
        '/groups/$groupId/schedules',
      ),
      if (can(GroupPermission.schedule))
        (
          'nav-scheduling',
          Icons.edit_calendar_outlined,
          l10n.tileScheduling,
          '/groups/$groupId/schedules/new',
        ),
      (
        'nav-tasks',
        Icons.task_alt,
        l10n.tileCreateTask,
        '/groups/$groupId/tasks',
      ),
      if (can(GroupPermission.manageGroupSettings))
        (
          'nav-settings',
          Icons.settings_outlined,
          l10n.settingsGroupMenu,
          '/groups/$groupId/settings',
        ),
    ];

    return Container(
      height: preferredSize.height,
      color: white,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        children: [
          for (final (key, icon, label, path) in items)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                key: Key(key),
                avatar: Icon(icon, size: 18, color: navy),
                label: Text(label),
                onPressed: () => context.push(path),
              ),
            ),
        ],
      ),
    );
  }
}
