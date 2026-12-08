import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'offline_banner.dart';
import '../settings/push_providers.dart';
import '../chat/chat_api.dart';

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
    final places = [
      (Icons.home_outlined, Icons.home_rounded, l10n.tabHome),
      (
        Icons.chat_bubble_outline_rounded,
        Icons.chat_bubble_rounded,
        l10n.tabChats,
      ),
      (Icons.diversity_3_outlined, Icons.diversity_3, l10n.tabCommunities),
      (Icons.settings_outlined, Icons.settings_rounded, l10n.tabSettings),
    ];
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
                      child: const Icon(Icons.link_rounded, color: white),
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
                for (final (icon, selected, label) in places)
                  NavigationRailDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: Text(label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1, color: navBorder),
            Expanded(child: page),
          ],
        ),
      );
    }
    return Scaffold(
      body: page,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: navBorder)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: go,
          destinations: [
            for (final (icon, selected, label) in places)
              NavigationDestination(
                icon: Icon(icon),
                selectedIcon: Icon(selected),
                label: label,
              ),
          ],
        ),
      ),
    );
  }
}
