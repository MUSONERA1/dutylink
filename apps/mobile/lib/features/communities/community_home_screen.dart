import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/hero_banner.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/action_grid.dart';
import '../groups/group_widgets.dart';
import 'communities_api.dart';
import 'community_nav.dart';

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

    return community.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(groupErrorMessage(l10n, e))),
      ),
      data: (c) {
        final admin = c.isAdmin && !c.archived;
        return CommunityScaffold(
          communityId: communityId,
          current: CommunityTab.overview,
          title: c.name,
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
              if (c.isAdmin)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Card(
                    key: const Key('super-admin-card'),
                    child: ListTile(
                      leading: const Icon(
                        Icons.verified_user_outlined,
                        color: navy,
                      ),
                      title: Text(l10n.communitySuperAdmin),
                      subtitle: Text(l10n.communitySuperAdminHelp),
                    ),
                  ),
                ),
              if (admin)
                ActionSection(
                  title: l10n.communityQuickStart,
                  tiles: [
                    ActionTile(
                      icon: Icons.assignment_outlined,
                      label: l10n.libraryNewDuty,
                      onTap: () => context.push(
                        '/communities/$communityId/library/new-duty',
                      ),
                    ),
                    ActionTile(
                      icon: Icons.task_alt,
                      label: l10n.libraryNewTask,
                      onTap: () => context.push(
                        '/communities/$communityId/library/new-task',
                      ),
                    ),
                    ActionTile(
                      icon: Icons.add_circle_outline,
                      label: l10n.tileAddGroup,
                      onTap: () =>
                          context.push('/communities/$communityId/add-group'),
                    ),
                    ActionTile(
                      icon: Icons.handshake_outlined,
                      label: l10n.communitySchedulingTitle,
                      onTap: () => context.pushReplacement(
                        '/communities/$communityId/scheduling',
                      ),
                    ),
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
