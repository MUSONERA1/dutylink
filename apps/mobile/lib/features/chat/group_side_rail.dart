import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/permissions.dart';
import 'chat_api.dart';
import 'chat_models.dart';

/// Whether the side menu shows words next to the symbols. Kept while the app is open.
final sideRailExpandedProvider = StateProvider<bool>((ref) => false);

class _Action {
  const _Action(this.icon, this.label, this.path, this.key);

  final IconData icon;
  final String label;
  final String path;
  final String key;
}

/// The side menu of a group chat: every action of the group as a symbol. The symbol at the top
/// opens the menu wider, with the words beside each symbol, and closes it again.
class GroupSideRail extends ConsumerWidget {
  const GroupSideRail({super.key, required this.chat});

  /// Width with symbols only, and with words.
  static const collapsedWidth = 56.0;
  static const expandedWidth = 224.0;

  final ConversationView chat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groupId = chat.groupId!;
    final expanded = ref.watch(sideRailExpandedProvider);
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    bool can(String p) => perms?.can(p) ?? false;

    final actions = <_Action>[
      _Action(Icons.group_add, l10n.groupsNew, '/groups/new', 'rail-new-group'),
      _Action(
        Icons.info_outline,
        l10n.groupInfoTitle,
        '/groups/$groupId',
        'rail-info',
      ),
      if (can(GroupPermission.manageDuties))
        _Action(
          Icons.assignment_outlined,
          l10n.tileCreateDuty,
          '/groups/$groupId/duties',
          'rail-duties',
        ),
      if (can(GroupPermission.schedule))
        _Action(
          Icons.edit_calendar_outlined,
          l10n.tileScheduling,
          '/groups/$groupId/schedules/new',
          'rail-scheduling',
        ),
      _Action(
        Icons.event_note_outlined,
        l10n.tileViewSchedule,
        '/groups/$groupId/schedules',
        'rail-schedules',
      ),
      _Action(
        Icons.swap_horiz,
        l10n.tileSwaps,
        '/groups/$groupId/swaps',
        'rail-swaps',
      ),
      _Action(
        Icons.task_alt,
        l10n.tileCreateTask,
        '/groups/$groupId/tasks',
        'rail-tasks',
      ),
      _Action(
        Icons.health_and_safety_outlined,
        l10n.tileMyStatus,
        '/groups/$groupId/my-status',
        'rail-status',
      ),
      if (can(GroupPermission.manageMembers))
        _Action(
          Icons.person_add_alt_1,
          l10n.tileAddMember,
          '/groups/$groupId/invite',
          'rail-add-member',
        ),
      if (can(GroupPermission.manageMembers))
        _Action(
          Icons.how_to_reg_outlined,
          l10n.groupJoinRequests,
          '/groups/$groupId/requests',
          'rail-requests',
        ),
      _Action(
        Icons.military_tech_outlined,
        l10n.rolesTitle,
        '/groups/$groupId/roles',
        'rail-roles',
      ),
      if (can(GroupPermission.viewStats))
        _Action(
          Icons.bar_chart,
          l10n.tileStats,
          '/groups/$groupId/stats',
          'rail-stats',
        ),
      if (can(GroupPermission.manageGroupSettings))
        _Action(
          Icons.settings_outlined,
          l10n.settingsGroupMenu,
          '/groups/$groupId/settings',
          'rail-settings',
        ),
    ];

    Widget tile(
      IconData icon,
      String label,
      VoidCallback onTap,
      String keyName,
    ) {
      if (!expanded) {
        return IconButton(
          key: Key(keyName),
          tooltip: label,
          icon: Icon(icon),
          onPressed: onTap,
        );
      }
      return ListTile(
        key: Key(keyName),
        dense: true,
        leading: Icon(icon),
        title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        onTap: onTap,
      );
    }

    return Material(
      elevation: expanded ? 8 : 0,
      color: surfaceSoft,
      child: Container(
        width: expanded ? expandedWidth : collapsedWidth,
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: borderSoft)),
        ),
        child: SafeArea(
          right: false,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            children: [
              // The symbol that opens and closes the words.
              tile(
                expanded ? Icons.menu_open : Icons.menu,
                expanded ? l10n.railHideLabels : l10n.railShowLabels,
                () => ref.read(sideRailExpandedProvider.notifier).state =
                    !expanded,
                'rail-toggle',
              ),
              const Divider(height: 8),
              for (final a in actions)
                tile(a.icon, a.label, () => context.push(a.path), a.key),
              const Divider(height: 8),
              tile(
                chat.muted ? Icons.volume_off : Icons.notifications_outlined,
                chat.muted ? l10n.chatUnmute : l10n.chatMute,
                () async {
                  try {
                    await ref
                        .read(chatApiProvider)
                        .setMuted(chat.id, !chat.muted);
                    ref.invalidate(conversationsProvider);
                  } catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                },
                'rail-mute',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
