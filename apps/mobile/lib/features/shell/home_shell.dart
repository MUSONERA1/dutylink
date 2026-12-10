import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'offline_banner.dart';
import '../settings/push_providers.dart';
import '../chat/chat_api.dart';
import '../chat/presence.dart';
import '../../core/reconnect.dart';
import '../home/attention.dart';

/// The main places of the app: Home, Chats, Communities, Settings. On a phone they are in a bar at
/// the bottom; on a wide screen (Chrome, a tablet) in a rail on the left, with the page beside it.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    ref.watch(
      deviceRegistrationProvider,
    ); // best-effort push token registration
    ref.watch(e2eSetupProvider); // this phone's encryption key, published
    ref.watch(presenceKeeperProvider); // "online" while DutyLink is open
    ref.watch(reconnectProvider); // offline banner, and fresh lists when back
    // As in a messenger: Chats first, with the number of unread messages; Home with what waits.
    final unread = (ref.watch(conversationsProvider).valueOrNull ?? const [])
        .fold(0, (n, c) => n + (c.muted ? 0 : c.unread));
    final waiting = (ref.watch(attentionProvider).valueOrNull ?? const []).fold(
      0,
      (n, i) => n + i.count,
    );
    final places = [
      (
        Icons.chat_bubble_outline_rounded,
        Icons.chat_bubble_rounded,
        l10n.tabChats,
        unread,
      ),
      (Icons.home_outlined, Icons.home_rounded, l10n.tabHome, waiting),
      (Icons.diversity_3_outlined, Icons.diversity_3, l10n.tabCommunities, 0),
      (Icons.settings_outlined, Icons.settings_rounded, l10n.tabSettings, 0),
    ];
    Widget badged(IconData icon, int count, String key) => Badge(
      key: Key(key),
      isLabelVisible: count > 0,
      backgroundColor: sky,
      label: Text(count > 99 ? '99+' : '$count'),
      child: Icon(icon),
    );
    void go(int i) => navigationShell.goBranch(
      i,
      initialLocation: i == navigationShell.currentIndex,
    );
    final page = Column(
      children: [
        const OfflineBanner(),
        Expanded(child: navigationShell),
      ],
    );
    final width = MediaQuery.sizeOf(context).width;
    if (width >= Breakpoints.wide) {
      final extended = width >= Breakpoints.extended;
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              key: const Key('nav-rail'),
              extended: extended,
              minExtendedWidth: 220,
              labelType: extended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.l),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: navy,
                        borderRadius: BorderRadius.circular(Radii.m),
                      ),
                      child: const Icon(Icons.link_rounded, color: onBrand),
                    ),
                    if (extended) ...[
                      const SizedBox(width: Space.m),
                      Text(
                        'DutyLink',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: navy,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: go,
              destinations: [
                for (final (i, (icon, selected, label, count))
                    in places.indexed)
                  NavigationRailDestination(
                    icon: badged(icon, count, 'tab-badge-$i'),
                    selectedIcon: badged(selected, count, 'tab-badge-on-$i'),
                    label: Text(label),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: navBorder),
            Expanded(child: page),
          ],
        ),
      );
    }
    return Scaffold(
      body: page,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: navBorder)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: go,
          destinations: [
            for (final (i, (icon, selected, label, count)) in places.indexed)
              NavigationDestination(
                icon: badged(icon, count, 'tab-badge-$i'),
                selectedIcon: badged(selected, count, 'tab-badge-on-$i'),
                label: label,
              ),
          ],
        ),
      ),
    );
  }
}
