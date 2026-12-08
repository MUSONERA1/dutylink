import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import 'chat_api.dart';
import 'group_actions.dart';
import '../requests/requests_api.dart';
import '../profile/profile.dart';
import 'chat_models.dart';
import '../../app/ui.dart';
import '../groups/permissions.dart';
import '../security/lock.dart';
import '../security/chat_security.dart';

/// Whether the side menu of a group chat is showing (hidden when the chat opens, so the
/// conversation is free). The menu symbol (three lines) in the top
/// bar flips it: the list slides away to the left and back in again.
final groupMenuOpenProvider = StateProvider<bool>((ref) => false);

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
    final canSetTimer = can(GroupPermission.manageGroupSettings);
    final group = ref
        .watch(myGroupsProvider)
        .valueOrNull
        ?.where((g) => g.id == chat.groupId)
        .firstOrNull;
    // Requests this person may confirm: as a handler, or chosen to confirm a kind of request.
    final requestCount = ref
        .watch(pendingRequestCountProvider(chat.groupId!))
        .valueOrNull;
    final entries = groupMenuEntries(
      l10n,
      groupId: chat.groupId!,
      can: can,
      inCommunity: group?.communityId != null,
      myId: ref.watch(profileProvider).valueOrNull?.id,
      confirmsRequests: (requestCount ?? 0) > 0,
      isAdmin: group?.isAdmin ?? false,
    );
    final joinCount =
        canHandleJoin(
          isAdmin: group?.isAdmin ?? false,
          inCommunity: group?.communityId != null,
          can: can,
        )
        ? ref.watch(joinRequestsProvider(chat.groupId!)).valueOrNull?.length
        : null;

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
                      for (final (i, a) in entries.indexed)
                        if (a.isSection)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
                            child: Text(
                              a.label,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: navy,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                  ),
                            ),
                          )
                        else
                          ListTile(
                            key: Key(a.key),
                            dense: true,
                            // Each place of the menu in a colour of its own, found at a glance.
                            leading: IconTile(
                              a.icon!,
                              size: 34,
                              tone: brightTones[i % brightTones.length],
                            ),
                            title: Text(
                              a.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: switch (a.badge) {
                              'join' when (joinCount ?? 0) > 0 => Badge(
                                label: Text('$joinCount'),
                              ),
                              'requests' when (requestCount ?? 0) > 0 => Badge(
                                label: Text('$requestCount'),
                              ),
                              _ => null,
                            },
                            onTap: () {
                              // Slide away, then open the screen.
                              ref.read(groupMenuOpenProvider.notifier).state =
                                  false;
                              context.push(a.path!);
                            },
                          ),
                      const Divider(),
                      if (canSetTimer)
                        ListTile(
                          key: const Key('menu-disappearing'),
                          dense: true,
                          leading: const Icon(
                            Icons.timer_outlined,
                            color: navy,
                          ),
                          title: Text(l10n.chatDisappearing),
                          subtitle: Text(
                            disappearLabel(l10n, chat.disappearSeconds),
                          ),
                          onTap: () =>
                              showDisappearingSheet(context, ref, chat),
                        ),
                      ListTile(
                        key: const Key('menu-lock-chat'),
                        dense: true,
                        leading: const Icon(Icons.lock_outline, color: navy),
                        title: Text(
                          ref
                                  .watch(lockSettingsProvider)
                                  .lockedChats
                                  .contains(chat.id)
                              ? l10n.chatUnlock
                              : l10n.chatLock,
                        ),
                        onTap: () => toggleChatLock(context, ref, chat.id),
                      ),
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
