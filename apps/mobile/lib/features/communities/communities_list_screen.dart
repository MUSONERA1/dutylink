import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'communities_api.dart';

/// The Communities tab: communities I administer or belong to through a group.
class CommunitiesListScreen extends ConsumerWidget {
  const CommunitiesListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final communities = ref.watch(myCommunitiesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabCommunities)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => context.push('/communities/new'),
        icon: const Icon(Icons.add_business),
        label: Text(l10n.communityNew),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myCommunitiesProvider);
          await ref.read(myCommunitiesProvider.future);
        },
        child: communities.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(groupErrorMessage(l10n, e))),
              ),
            ],
          ),
          data: (list) => list.isEmpty
              ? ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        l10n.communitiesEmpty,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                )
              : ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final c = list[i];
                    return ListTile(
                      leading: GroupAvatar(name: c.name),
                      title: Text(c.name),
                      subtitle: Text(
                        '${l10n.communityGroupsCount(c.groupCount)} · '
                        '${l10n.communityPeopleCount(c.memberCount)}',
                      ),
                      trailing: c.archived
                          ? Chip(label: Text(l10n.communityArchivedLabel))
                          : c.isAdmin
                          ? Chip(label: Text(l10n.groupAdminLabel))
                          : null,
                      onTap: () => context.push('/communities/${c.id}'),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
