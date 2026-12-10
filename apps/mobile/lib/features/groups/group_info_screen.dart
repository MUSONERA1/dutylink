import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/hero_banner.dart';
import '../../app/theme.dart';
import '../../core/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../profile/avatar_view.dart';
import '../communities/communities_api.dart';
import '../chat/chat_api.dart';
import 'group_images.dart';
import 'group_top_nav.dart';
import 'group_widgets.dart';
import 'groups_api.dart';
import 'groups_models.dart';

class GroupInfoScreen extends ConsumerWidget {
  const GroupInfoScreen({super.key, required this.groupId});

  final String groupId;

  Future<void> _leave(
    BuildContext context,
    WidgetRef ref,
    GroupSummary group,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (group.isAdmin) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.groupAdminMustTransfer)));
      return;
    }
    final ok = await confirm(
      context,
      title: l10n.groupLeaveTitle,
      body: l10n.groupLeaveBody,
      confirmLabel: l10n.groupLeaveConfirm,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(groupsApiProvider).leave(groupId);
      ref.invalidate(myGroupsProvider);
      if (context.mounted) context.go('/chats');
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    GroupSummary group,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.groupDeleteTitle(group.name),
      body: l10n.groupDeleteBody,
      confirmLabel: l10n.groupDeleteConfirm,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref
          .read(supabaseClientProvider)
          .rpc('delete_group', params: {'p_group': groupId});
      ref.invalidate(myGroupsProvider);
      ref.invalidate(conversationsProvider);
      if (context.mounted) context.go('/chats');
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _leaveCommunity(
    BuildContext context,
    WidgetRef ref,
    GroupSummary group,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.leaveCommunityTitle(group.communityName ?? ''),
      body: l10n.leaveCommunityBody,
      confirmLabel: l10n.leaveCommunity,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(communitiesApiProvider).leaveCommunity(groupId);
      ref.invalidate(myGroupsProvider);
      ref.invalidate(myCommunitiesProvider);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(myGroupsProvider);
    final members = ref.watch(groupMembersProvider(groupId));

    return groups.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(groupErrorMessage(l10n, e))),
      ),
      data: (list) {
        final group = list.where((g) => g.id == groupId).firstOrNull;
        if (group == null) {
          // Removed, left, or never a member: nothing to show (V-1).
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.errorForbidden)),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(group.name),
            bottom: GroupTopNav(groupId: groupId),
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(myGroupsProvider);
              ref.invalidate(groupMembersProvider(groupId));
              ref.invalidate(permissionsProvider(groupId));
              ref.invalidate(groupBannerUrlProvider(groupId));
              await ref.read(myGroupsProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                GestureDetector(
                  key: const Key('group-banner'),
                  onTap: () => showGroupImageActions(
                    context,
                    groupId: groupId,
                    groupName: group.name,
                    imageUrl: ref
                        .read(groupBannerUrlProvider(groupId))
                        .valueOrNull,
                    onGroupPage: true,
                  ),
                  child: HeroBanner(
                    backgroundUrl: ref
                        .watch(groupBannerUrlProvider(groupId))
                        .valueOrNull,
                    minHeight: 260,
                    coverSeed: group.name,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      TappableGroupAvatar(
                        groupId: groupId,
                        onGroupPage: true,
                        name: group.name,
                        photoPath: group.photoPath,
                        radius: 48,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        group.name,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: onBrand,
                              fontWeight: FontWeight.w800,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      const AccentBar(),
                      if (group.description != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          group.description!,
                          style: const TextStyle(color: onBrand),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (group.communityName != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          l10n.partOfCommunity(group.communityName!),
                          style: const TextStyle(
                            color: onBrand,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        '${l10n.groupMemberCount(group.memberCount)} · ${group.timezone}',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: onBrand),
                      ),
                    ],
                  ),
                ),
                // The actions of a group are in the links bar and the menu over the chat; this page
                // informs. Only what is about the group's place in a community is here.
                if (group.isAdmin)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Card(
                      child: group.communityId == null
                          ? ListTile(
                              key: const Key('join-community'),
                              leading: const Icon(Icons.apartment),
                              title: Text(l10n.joinCommunity),
                              subtitle: Text(l10n.joinCommunityHelp),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => context.push(
                                '/groups/$groupId/join-community',
                              ),
                            )
                          : ListTile(
                              key: const Key('leave-community'),
                              leading: const Icon(Icons.logout),
                              title: Text(l10n.leaveCommunity),
                              subtitle: Text(
                                l10n.partOfCommunity(group.communityName ?? ''),
                              ),
                              onTap: () => _leaveCommunity(context, ref, group),
                            ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    l10n.groupMembers(group.memberCount),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                members.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(groupErrorMessage(l10n, e)),
                  ),
                  data: (list) => Column(
                    children: [
                      for (final m in list)
                        ListTile(
                          leading: AvatarView(
                            name: m.displayName,
                            photoPath: m.photoPath,
                          ),
                          title: Text(m.displayName),
                          subtitle: _memberSubtitle(m),
                          trailing: m.isAdmin
                              ? Chip(
                                  label: Text(l10n.groupAdminLabel),
                                  visualDensity: VisualDensity.compact,
                                )
                              : m.isDisabled
                              ? Chip(
                                  avatar: const Icon(Icons.block, size: 16),
                                  label: Text(l10n.memberDisabled),
                                  visualDensity: VisualDensity.compact,
                                )
                              : const Icon(Icons.chevron_right),
                          onTap: () => context.push(
                            '/groups/$groupId/members/${m.userId}',
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(),
                if (group.isAdmin)
                  ListTile(
                    key: const Key('delete-group'),
                    leading: Icon(
                      Icons.delete_forever,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: Text(
                      l10n.groupDelete,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    onTap: () => _delete(context, ref, group),
                  )
                else
                  ListTile(
                    leading: Icon(
                      Icons.exit_to_app,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: Text(
                      l10n.groupLeave,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    onTap: () => _leave(context, ref, group),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// "Leader 1 · Sergeant", falling back to the member's "about" line.
Widget? _memberSubtitle(GroupMemberView m) {
  final parts = [
    if (m.roleName != null) m.roleName!,
    if (m.rankTitle != null) m.rankTitle!,
  ];
  if (parts.isNotEmpty) return Text(parts.join(' · '));
  return m.about != null ? Text(m.about!) : null;
}
