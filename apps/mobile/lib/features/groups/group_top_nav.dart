import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'groups_api.dart';
import 'permissions.dart';
import '../requests/my_status_screen.dart' show openGroupForm;
import '../requests/request_types.dart';

/// The links bar under the title of a group: Members, View schedule, Scheduling, Task, Settings,
/// then each form of the group by its name. Scheduling and Settings only show for people who may use them. Scrolls sideways
/// when the phone is narrow.
class GroupTopNav extends ConsumerStatefulWidget
    implements PreferredSizeWidget {
  const GroupTopNav({super.key, required this.groupId, this.leading});

  final String groupId;

  /// A fixed button before the scrolling links (the side menu button in a group chat).
  final Widget? leading;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  ConsumerState<GroupTopNav> createState() => _GroupTopNavState();
}

class _GroupTopNavState extends ConsumerState<GroupTopNav> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groupId = widget.groupId;
    final l10n = AppLocalizations.of(context);
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    bool can(String p) => perms?.can(p) ?? false;

    final forms =
        ref.watch(requestTypesProvider(groupId)).valueOrNull ??
        const <RequestType>[];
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
      height: widget.preferredSize.height,
      color: white,
      // The thin track under the links shows how far the bar is scrolled: the thumb is at the
      // left at the start, in the middle in the middle, and at the right at the end.
      child: Row(
        children: [
          if (widget.leading != null) widget.leading!,
          Expanded(
            child: Scrollbar(
              key: const Key('nav-scrollbar'),
              controller: _scroll,
              thumbVisibility: true,
              thickness: 3,
              radius: const Radius.circular(3),
              child: ListView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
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
                  // Each form of the group by its name: tapping opens it to fill in (a closed one
                  // says the admin closed it).
                  for (final f in forms)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        key: Key('nav-form-${f.id}'),
                        avatar: Icon(
                          f.active
                              ? Icons.dynamic_form_outlined
                              : Icons.lock_outline,
                          size: 18,
                          color: f.active ? sky : textMuted,
                        ),
                        label: Text(f.name),
                        onPressed: () => openGroupForm(
                          context,
                          ref,
                          groupId: groupId,
                          type: f,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
