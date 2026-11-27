import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/hero_banner.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'communities_api.dart';
import 'community_get_started.dart';
import 'community_nav.dart';
import 'community_overview_card.dart';

/// Community home: header banner, what everybody can open, and the admin tools.
/// Outsiders never get here: the server answers them "not found".
class CommunityHomeScreen extends ConsumerWidget {
  const CommunityHomeScreen({super.key, required this.communityId});

  final String communityId;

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
                  child: Row(
                    key: const Key('super-admin-card'),
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: navy,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.communitySuperAdmin,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              if (admin) CommunityGetStarted(communityId: communityId),
              if (c.isAdmin) CommunityOverviewCard(communityId: communityId),
            ],
          ),
        );
      },
    );
  }
}
