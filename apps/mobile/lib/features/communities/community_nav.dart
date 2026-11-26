import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../chat/chat_api.dart';
import '../groups/group_widgets.dart';
import 'communities_api.dart';

/// The places at the bottom of a community.
enum CommunityTab { overview, groups, library, scheduling, announcements }

/// The page of a community: a title bar with the links under it, the page itself, and the bar
/// at the bottom to move between the main places of the community.
class CommunityScaffold extends ConsumerWidget {
  const CommunityScaffold({
    super.key,
    required this.communityId,
    required this.current,
    required this.title,
    required this.body,
    this.floatingActionButton,
    this.actions = const [],
  });

  final String communityId;
  final CommunityTab current;
  final String title;
  final Widget body;
  final Widget? floatingActionButton;
  final List<Widget> actions;

  Future<void> _go(
    BuildContext context,
    WidgetRef ref,
    CommunityTab tab,
  ) async {
    if (tab == current) return;
    switch (tab) {
      case CommunityTab.overview:
        context.pushReplacement('/communities/$communityId');
      case CommunityTab.groups:
        context.pushReplacement('/communities/$communityId/groups');
      case CommunityTab.library:
        context.pushReplacement('/communities/$communityId/library');
      case CommunityTab.scheduling:
        context.pushReplacement('/communities/$communityId/scheduling');
      case CommunityTab.announcements:
        try {
          final id = await ref
              .read(chatApiProvider)
              .announcementsConversation(communityId);
          if (context.mounted) context.push('/chat/$id');
        } catch (e) {
          if (context.mounted) showError(context, e);
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: actions,
        bottom: CommunityTopNav(communityId: communityId),
      ),
      body: body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: NavigationBar(
        key: const Key('community-bottom-nav'),
        selectedIndex: current.index,
        onDestinationSelected: (i) => _go(context, ref, CommunityTab.values[i]),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: l10n.communityTabOverview,
          ),
          NavigationDestination(
            icon: const Icon(Icons.groups_outlined),
            selectedIcon: const Icon(Icons.groups),
            label: l10n.communityTabGroups,
          ),
          NavigationDestination(
            icon: const Icon(Icons.assignment_outlined),
            selectedIcon: const Icon(Icons.assignment),
            label: l10n.communityTabLibrary,
          ),
          NavigationDestination(
            icon: const Icon(Icons.event_note_outlined),
            selectedIcon: const Icon(Icons.event_note),
            label: l10n.communityTabScheduling,
          ),
          NavigationDestination(
            icon: const Icon(Icons.campaign_outlined),
            selectedIcon: const Icon(Icons.campaign),
            label: l10n.communityTabAnnouncements,
          ),
        ],
      ),
    );
  }
}

/// The links under the title of a community: directory, groups tools, admins, settings. A thin
/// track shows how far the row is scrolled.
class CommunityTopNav extends ConsumerStatefulWidget
    implements PreferredSizeWidget {
  const CommunityTopNav({super.key, required this.communityId});

  final String communityId;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  ConsumerState<CommunityTopNav> createState() => _CommunityTopNavState();
}

class _CommunityTopNavState extends ConsumerState<CommunityTopNav> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final id = widget.communityId;
    final community = ref.watch(communityProvider(id)).valueOrNull;
    final admin =
        (community?.isAdmin ?? false) && !(community?.archived ?? false);
    final items = <(String, IconData, String, String)>[
      (
        'nav-directory',
        Icons.contacts_outlined,
        l10n.tileDirectory,
        '/communities/$id/directory',
      ),
      if (admin)
        (
          'nav-add-group',
          Icons.add_circle_outline,
          l10n.tileAddGroup,
          '/communities/$id/add-group',
        ),
      if (admin)
        ('nav-links', Icons.link, l10n.tileLinkGroup, '/communities/$id/links'),
      if (community?.isAdmin ?? false)
        (
          'nav-admins',
          Icons.admin_panel_settings_outlined,
          l10n.tileCoAdmins,
          '/communities/$id/admins',
        ),
      if (community?.isAdmin ?? false)
        (
          'nav-settings',
          Icons.settings_outlined,
          l10n.tileCommunitySettings,
          '/communities/$id/settings',
        ),
    ];
    return Container(
      height: widget.preferredSize.height,
      color: white,
      child: Scrollbar(
        key: const Key('community-nav-scrollbar'),
        controller: _scroll,
        thumbVisibility: true,
        trackVisibility: true,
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
          ],
        ),
      ),
    );
  }
}
