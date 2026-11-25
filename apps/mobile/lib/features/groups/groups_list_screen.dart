import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../communities/communities_api.dart';
import 'group_images.dart';
import 'group_widgets.dart';
import 'groups_api.dart';

/// The Chats tab for now: the groups I belong to. Chat conversations arrive in
/// Phase 5 and will list these groups together with direct chats.
class GroupsListScreen extends ConsumerWidget {
  const GroupsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(myGroupsProvider);
    final invitations = ref.watch(myInvitationsProvider);
    final pending =
        (invitations.valueOrNull?.length ?? 0) +
        (ref.watch(myAssignmentsProvider).valueOrNull?.length ?? 0) +
        (ref.watch(myCommunityInvitesProvider).valueOrNull?.length ?? 0);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.groupsTitle),
        actions: [
          IconButton(
            tooltip: l10n.groupsInvitations,
            onPressed: () => context.push('/invitations'),
            icon: Badge(
              isLabelVisible: pending > 0,
              label: Text('$pending'),
              child: const Icon(Icons.mail_outline),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'join') context.push('/join');
              if (value == 'contacts') context.push('/contacts');
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'join',
                child: Text(l10n.groupsJoinWithLink),
              ),
              PopupMenuItem(
                value: 'contacts',
                child: Text(l10n.settingsContacts),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => context.push('/groups/new'),
        icon: const Icon(Icons.group_add),
        label: Text(l10n.groupsNew),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myInvitationsProvider);
          ref.invalidate(myGroupsProvider);
          await ref.read(myGroupsProvider.future);
        },
        child: groups.when(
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
                        l10n.groupsEmpty,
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
                    final g = list[i];
                    return ListTile(
                      leading: TappableGroupAvatar(
                        groupId: g.id,
                        name: g.name,
                        photoPath: g.photoPath,
                      ),
                      title: Text(g.name),
                      subtitle: Text(l10n.groupMemberCount(g.memberCount)),
                      trailing: g.isAdmin
                          ? Chip(
                              label: Text(l10n.groupAdminLabel),
                              visualDensity: VisualDensity.compact,
                            )
                          : null,
                      onTap: () => context.push('/groups/${g.id}'),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
