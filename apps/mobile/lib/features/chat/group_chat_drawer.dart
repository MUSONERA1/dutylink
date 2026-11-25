import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_images.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/permissions.dart';
import 'chat_api.dart';
import 'chat_models.dart';

/// The side menu of a group chat: opened with the menu symbol, closed by tapping outside or
/// swiping it away. Sections open and close; what a person may do depends on their role.
class GroupChatDrawer extends ConsumerWidget {
  const GroupChatDrawer({super.key, required this.chat});

  final ConversationView chat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groupId = chat.groupId!;
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    final banner = ref.watch(groupBannerUrlProvider(groupId)).valueOrNull;
    bool can(String p) => perms?.can(p) ?? false;

    /// Closes the menu, then opens the screen.
    void go(String path) {
      Navigator.of(context).pop();
      context.push(path);
    }

    Widget item(IconData icon, String label, String path, {String? keyName}) =>
        ListTile(
          key: keyName == null ? null : Key(keyName),
          dense: true,
          contentPadding: const EdgeInsets.only(left: 32, right: 16),
          leading: Icon(icon, size: 22),
          title: Text(label),
          onTap: () => go(path),
        );

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // The group on top: banner, picture and name.
          Container(
            height: 170,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: navy,
              image: banner == null
                  ? null
                  : DecorationImage(
                      image: NetworkImage(banner),
                      fit: BoxFit.cover,
                    ),
            ),
            foregroundDecoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x261B3168), Color(0xCC1B3168)],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GroupAvatar(
                  name: chat.title,
                  photoPath: chat.photoPath,
                  radius: 30,
                ),
                const SizedBox(height: 8),
                Text(
                  chat.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            key: const Key('drawer-info'),
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.groupInfoTitle),
            onTap: () => go('/groups/$groupId'),
          ),
          ExpansionTile(
            key: const Key('drawer-duties'),
            leading: const Icon(Icons.assignment_outlined),
            title: Text(l10n.drawerDutiesSection),
            children: [
              if (can(GroupPermission.manageDuties))
                item(
                  Icons.assignment_outlined,
                  l10n.tileCreateDuty,
                  '/groups/$groupId/duties',
                ),
              if (can(GroupPermission.schedule))
                item(
                  Icons.edit_calendar_outlined,
                  l10n.tileScheduling,
                  '/groups/$groupId/schedules/new',
                ),
              item(
                Icons.event_note_outlined,
                l10n.tileViewSchedule,
                '/groups/$groupId/schedules',
              ),
              item(Icons.swap_horiz, l10n.tileSwaps, '/groups/$groupId/swaps'),
            ],
          ),
          ExpansionTile(
            key: const Key('drawer-tasks'),
            leading: const Icon(Icons.task_alt),
            title: Text(l10n.tileCreateTask),
            children: [
              item(
                Icons.task_alt,
                l10n.drawerTaskList,
                '/groups/$groupId/tasks',
              ),
              item(
                Icons.health_and_safety_outlined,
                l10n.tileMyStatus,
                '/groups/$groupId/my-status',
              ),
            ],
          ),
          ExpansionTile(
            key: const Key('drawer-people'),
            leading: const Icon(Icons.people_outline),
            title: Text(l10n.drawerPeopleSection),
            children: [
              if (can(GroupPermission.manageMembers))
                item(
                  Icons.person_add_alt_1,
                  l10n.tileAddMember,
                  '/groups/$groupId/invite',
                ),
              if (can(GroupPermission.manageMembers))
                item(
                  Icons.how_to_reg_outlined,
                  l10n.groupJoinRequests,
                  '/groups/$groupId/requests',
                ),
              item(
                Icons.military_tech_outlined,
                l10n.rolesTitle,
                '/groups/$groupId/roles',
              ),
              if (can(GroupPermission.viewStats))
                item(Icons.bar_chart, l10n.tileStats, '/groups/$groupId/stats'),
            ],
          ),
          if (can(GroupPermission.manageGroupSettings))
            ListTile(
              key: const Key('drawer-settings'),
              leading: const Icon(Icons.settings_outlined),
              title: Text(l10n.settingsGroupMenu),
              onTap: () => go('/groups/$groupId/settings'),
            ),
          const Divider(),
          SwitchListTile(
            key: const Key('drawer-mute'),
            secondary: Icon(
              chat.muted ? Icons.volume_off : Icons.notifications_outlined,
            ),
            title: Text(l10n.chatMute),
            value: chat.muted,
            onChanged: (v) async {
              try {
                await ref.read(chatApiProvider).setMuted(chat.id, v);
                ref.invalidate(conversationsProvider);
              } catch (e) {
                if (context.mounted) showError(context, e);
              }
            },
          ),
        ],
      ),
    );
  }
}
