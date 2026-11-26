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

/// Whether the side menu of a group chat is showing (hidden when the chat opens, so the
/// conversation is free). The menu symbol (three lines) in the top
/// bar flips it: the list slides away to the left and back in again.
final groupMenuOpenProvider = StateProvider<bool>((ref) => false);

class _Action {
  const _Action(this.icon, this.label, this.path, this.key);

  final IconData icon;
  final String label;
  final String path;
  final String key;
}

/// The side menu of a group chat, over the left part of the conversation: a symbol and its name
/// for every action of the group. Tap the dim part or the menu symbol to slide it away.
class GroupSideMenu extends ConsumerStatefulWidget {
  const GroupSideMenu({super.key, required this.chat});

  final ConversationView chat;

  static const width = 252.0;

  @override
  ConsumerState<GroupSideMenu> createState() => _GroupSideMenuState();
}

class _GroupSideMenuState extends ConsumerState<GroupSideMenu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      value: ref.read(groupMenuOpenProvider) ? 1 : 0,
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _slide = Tween(
      begin: const Offset(-1, 0),
      end: Offset.zero,
    ).animate(curved);
    _fade = curved;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<_Action> _actions(AppLocalizations l10n, bool Function(String) can) {
    final groupId = widget.chat.groupId!;
    return [
      _Action(Icons.group_add, l10n.groupsNew, '/groups/new', 'menu-new-group'),
      _Action(
        Icons.info_outline,
        l10n.groupInfoTitle,
        '/groups/$groupId',
        'menu-info',
      ),
      _Action(
        Icons.people_outline,
        l10n.navMembers,
        '/groups/$groupId/members',
        'menu-members',
      ),
      _Action(
        Icons.campaign_outlined,
        l10n.groupAnnouncementsTitle,
        '/groups/$groupId/announcements',
        'menu-announcements',
      ),
      if (can(GroupPermission.manageDuties))
        _Action(
          Icons.assignment_outlined,
          l10n.tileCreateDuty,
          '/groups/$groupId/duties',
          'menu-duties',
        ),
      if (can(GroupPermission.schedule))
        _Action(
          Icons.edit_calendar_outlined,
          l10n.tileScheduling,
          '/groups/$groupId/schedules/new',
          'menu-scheduling',
        ),
      _Action(
        Icons.event_note_outlined,
        l10n.tileViewSchedule,
        '/groups/$groupId/schedules',
        'menu-schedules',
      ),
      _Action(
        Icons.swap_horiz,
        l10n.tileSwaps,
        '/groups/$groupId/swaps',
        'menu-swaps',
      ),
      _Action(
        Icons.task_alt,
        l10n.tileCreateTask,
        '/groups/$groupId/tasks',
        'menu-tasks',
      ),
      _Action(
        Icons.health_and_safety_outlined,
        l10n.tileMyStatus,
        '/groups/$groupId/my-status',
        'menu-status',
      ),
      if (can(GroupPermission.manageMembers))
        _Action(
          Icons.person_add_alt_1,
          l10n.tileAddMember,
          '/groups/$groupId/invite',
          'menu-add-member',
        ),
      if (can(GroupPermission.manageMembers))
        _Action(
          Icons.how_to_reg_outlined,
          l10n.groupJoinRequests,
          '/groups/$groupId/requests',
          'menu-requests',
        ),
      if (can(GroupPermission.viewStats))
        _Action(
          Icons.bar_chart,
          l10n.tileStats,
          '/groups/$groupId/stats',
          'menu-stats',
        ),
      if (can(GroupPermission.manageGroupSettings))
        _Action(
          Icons.settings_outlined,
          l10n.settingsGroupMenu,
          '/groups/$groupId/settings',
          'menu-settings',
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chat = widget.chat;
    final open = ref.watch(groupMenuOpenProvider);
    // Slide in or out whenever the menu symbol is pressed.
    if (open &&
        _controller.status != AnimationStatus.forward &&
        _controller.value < 1) {
      _controller.forward();
    } else if (!open &&
        _controller.status != AnimationStatus.reverse &&
        _controller.value > 0) {
      _controller.reverse();
    }
    final perms = ref.watch(permissionsProvider(chat.groupId!)).valueOrNull;
    bool can(String p) => perms?.can(p) ?? false;
    final actions = _actions(l10n, can);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        // Nothing is built (or tappable) once it has slid fully away.
        if (_controller.isDismissed) return const SizedBox.shrink();
        return Stack(
          children: [
            // The dim part behind the menu: tap it to hide the menu.
            Positioned.fill(
              child: GestureDetector(
                key: const Key('menu-scrim'),
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    ref.read(groupMenuOpenProvider.notifier).state = false,
                child: FadeTransition(
                  opacity: _fade,
                  child: const ColoredBox(color: Color(0x59000000)),
                ),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: GroupSideMenu.width,
              child: SlideTransition(
                position: _slide,
                child: Material(
                  elevation: 12,
                  color: white,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      for (final a in actions)
                        ListTile(
                          key: Key(a.key),
                          dense: true,
                          leading: Icon(a.icon, color: navy),
                          title: Text(
                            a.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () {
                            // Slide away, then open the screen.
                            ref.read(groupMenuOpenProvider.notifier).state =
                                false;
                            context.push(a.path);
                          },
                        ),
                      const Divider(),
                      ListTile(
                        key: const Key('menu-mute'),
                        dense: true,
                        leading: Icon(
                          chat.muted
                              ? Icons.volume_off
                              : Icons.notifications_outlined,
                          color: navy,
                        ),
                        title: Text(
                          chat.muted ? l10n.chatUnmute : l10n.chatMute,
                        ),
                        onTap: () async {
                          try {
                            await ref
                                .read(chatApiProvider)
                                .setMuted(chat.id, !chat.muted);
                            ref.invalidate(conversationsProvider);
                          } catch (e) {
                            if (context.mounted) showError(context, e);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
