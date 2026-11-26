import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../chat/chat_api.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import 'communities_api.dart';
import 'communities_models.dart';
import 'community_nav.dart';
import 'person_picker.dart';

/// Groups of a community. My groups come first and open; the others are greyed
/// "Not a member": being in a community never opens other groups' content (V-3).
class CommunityGroupsScreen extends ConsumerWidget {
  const CommunityGroupsScreen({super.key, required this.communityId});

  final String communityId;

  Future<void> _changeAdmin(
    BuildContext context,
    WidgetRef ref,
    CommunityGroupView group,
  ) async {
    final l10n = AppLocalizations.of(context);
    final person = await pickPerson(context, communityId: communityId);
    if (person == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(communitiesApiProvider)
          .setGroupAdmin(communityId, group.id, person.id);
      ref.invalidate(communityGroupsProvider(communityId));
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.adminChangeRequested)),
      );
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  /// Each group of a community has its own chat area: only its members chat there.
  Future<void> _openChat(
    BuildContext context,
    WidgetRef ref,
    CommunityGroupView group,
  ) async {
    try {
      final id = await ref.read(chatApiProvider).groupConversation(group.id);
      if (context.mounted) context.push('/chat/$id');
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    CommunityGroupView group,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.removeFromCommunityTitle(group.name),
      body: l10n.removeFromCommunityBody,
      confirmLabel: l10n.groupRemoveConfirm,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(communitiesApiProvider).removeGroup(communityId, group.id);
      ref.invalidate(communityGroupsProvider(communityId));
      ref.invalidate(communityProvider(communityId));
      ref.invalidate(myGroupsProvider);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(communityGroupsProvider(communityId));
    final isAdmin =
        ref.watch(communityProvider(communityId)).valueOrNull?.isAdmin ?? false;

    return CommunityScaffold(
      communityId: communityId,
      current: CommunityTab.groups,
      title: l10n.communityGroupsTitle,
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              heroTag: null,
              key: const Key('add-group-fab'),
              icon: const Icon(Icons.add),
              label: Text(l10n.tileAddGroup),
              onPressed: () =>
                  context.push('/communities/$communityId/add-group'),
            )
          : null,
      body: groups.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (list) => ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final g = list[i];
            return Opacity(
              opacity: g.isMember ? 1 : 0.65,
              child: ListTile(
                leading: GroupAvatar(name: g.name, photoPath: null),
                title: Text(g.name),
                subtitle: Text(
                  '${l10n.groupMemberCount(g.memberCount)} · '
                  '${l10n.groupAdminName(g.adminName)}'
                  '${g.isMember ? '' : '\n${l10n.notAMember}'}',
                ),
                isThreeLine: !g.isMember,
                trailing: isAdmin
                    ? PopupMenuButton<String>(
                        onSelected: (v) => v == 'admin'
                            ? _changeAdmin(context, ref, g)
                            : _remove(context, ref, g),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'admin',
                            child: Text(l10n.changeAdmin),
                          ),
                          PopupMenuItem(
                            value: 'remove',
                            child: Text(l10n.removeFromCommunity),
                          ),
                        ],
                      )
                    : null,
                onTap: g.isMember ? () => _openChat(context, ref, g) : null,
              ),
            );
          },
        ),
      ),
    );
  }
}
