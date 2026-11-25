import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/hero_banner.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../chat/chat_api.dart';
import '../groups/action_grid.dart';
import '../groups/group_widgets.dart';
import 'communities_api.dart';

/// Community home: header banner, what everybody can open, and the admin tools.
/// Outsiders never get here: the server answers them "not found".
class CommunityHomeScreen extends ConsumerWidget {
  const CommunityHomeScreen({super.key, required this.communityId});

  final String communityId;

  Future<void> _archive(
    BuildContext context,
    WidgetRef ref,
    String name,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.communityArchiveTitle(name),
      body: l10n.communityArchiveBody,
      confirmLabel: l10n.communityArchiveConfirm,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(communitiesApiProvider).archiveCommunity(communityId);
      ref.invalidate(communityProvider(communityId));
      ref.invalidate(myCommunitiesProvider);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final community = ref.watch(communityProvider(communityId));
    final requests =
        ref.watch(linkRequestsProvider(communityId)).valueOrNull?.length ?? 0;

    return community.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(groupErrorMessage(l10n, e))),
      ),
      data: (c) {
        final admin = c.isAdmin && !c.archived;
        return Scaffold(
          appBar: AppBar(title: Text(c.name)),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              HeroBanner(
                title: c.name,
                children: [
                  if (c.description != null) ...[
                    const SizedBox(height: 10),
                    Text(c.description!, style: const TextStyle(color: white)),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    '${l10n.communityGroupsCount(c.groupCount)} · '
                    '${l10n.communityPeopleCount(c.memberCount)}'
                    '${c.archived ? ' · ${l10n.communityArchivedLabel}' : ''}',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: white),
                  ),
                ],
              ),
              ActionSection(
                title: l10n.sectionMembers,
                tiles: [
                  ActionTile(
                    icon: Icons.groups_outlined,
                    label: l10n.tileGroups,
                    onTap: () =>
                        context.push('/communities/$communityId/groups'),
                  ),
                  ActionTile(
                    icon: Icons.contacts_outlined,
                    label: l10n.tileDirectory,
                    onTap: () =>
                        context.push('/communities/$communityId/directory'),
                  ),
                  ActionTile(
                    icon: Icons.campaign_outlined,
                    label: l10n.tileAnnouncements,
                    onTap: () async {
                      try {
                        final id = await ref
                            .read(chatApiProvider)
                            .announcementsConversation(communityId);
                        if (context.mounted) context.push('/chat/$id');
                      } catch (e) {
                        if (context.mounted) showError(context, e);
                      }
                    },
                  ),
                  ActionTile(
                    icon: Icons.dashboard_outlined,
                    label: l10n.tileOverview,
                    soon: true,
                  ),
                ],
              ),
              ActionSection(
                title: l10n.sectionAdminTools,
                tiles: [
                  if (admin)
                    ActionTile(
                      icon: Icons.add_circle_outline,
                      label: l10n.tileAddGroup,
                      onTap: () =>
                          context.push('/communities/$communityId/add-group'),
                    ),
                  if (admin)
                    ActionTile(
                      icon: Icons.link,
                      label: l10n.tileLinkGroup,
                      badge: requests,
                      onTap: () =>
                          context.push('/communities/$communityId/links'),
                    ),
                  if (c.isAdmin)
                    ActionTile(
                      icon: Icons.admin_panel_settings_outlined,
                      label: l10n.tileCoAdmins,
                      onTap: () =>
                          context.push('/communities/$communityId/admins'),
                    ),
                  if (admin)
                    ActionTile(
                      icon: Icons.settings_outlined,
                      label: l10n.tileCommunitySettings,
                      onTap: () =>
                          context.push('/communities/$communityId/settings'),
                    ),
                  if (admin)
                    ActionTile(
                      icon: Icons.archive_outlined,
                      label: l10n.tileArchive,
                      onTap: () => _archive(context, ref, c.name),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
