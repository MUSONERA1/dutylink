import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/hero_banner.dart';
import '../../app/theme.dart';
import '../../core/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../profile/avatar_view.dart';
import '../profile/profile.dart';
import '../communities/communities_api.dart';
import '../requests/requests_api.dart';
import '../chat/chat_api.dart';
import 'action_grid.dart';
import 'group_images.dart';
import 'group_widgets.dart';
import 'groups_api.dart';
import 'groups_models.dart';
import 'member_role_sheet.dart';
import 'permissions.dart';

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

  Future<void> _transfer(
    BuildContext context,
    WidgetRef ref,
    GroupMemberView member,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.groupTransferTitle(member.displayName),
      body: l10n.groupTransferBody,
      confirmLabel: l10n.groupTransferConfirm,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(groupsApiProvider).transferAdmin(groupId, member.userId);
      ref.invalidate(myGroupsProvider);
      ref.invalidate(groupMembersProvider(groupId));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    GroupMemberView member,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.groupRemoveTitle(member.displayName),
      body: l10n.groupRemoveBody,
      confirmLabel: l10n.groupRemoveConfirm,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(groupsApiProvider).removeMember(groupId, member.userId);
      ref.invalidate(groupMembersProvider(groupId));
      ref.invalidate(myGroupsProvider);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(myGroupsProvider);
    final members = ref.watch(groupMembersProvider(groupId));
    final myId = ref.watch(profileProvider).valueOrNull?.id;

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
        // What this person may do comes from the server (admin = everything,
        // leader = their role's responsibilities, member = nothing).
        final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
        final canManage = perms?.canManageMembers ?? false;
        final canRoles = perms?.canManageRoles ?? false;
        final canSettings = perms?.canManageSettings ?? false;

        return Scaffold(
          appBar: AppBar(title: Text(group.name)),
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
                              color: white,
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
                          style: const TextStyle(color: white),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (group.communityName != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          l10n.partOfCommunity(group.communityName!),
                          style: const TextStyle(
                            color: white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        '${l10n.groupMemberCount(group.memberCount)} · ${group.timezone}',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: white),
                      ),
                    ],
                  ),
                ),
                ActionSection(
                  title: l10n.sectionGroup,
                  tiles: [
                    if (perms?.can(GroupPermission.manageDuties) ?? false)
                      ActionTile(
                        icon: Icons.assignment_outlined,
                        label: l10n.tileCreateDuty,
                        onTap: () => context.push('/groups/$groupId/duties'),
                      ),
                    if (perms?.can(GroupPermission.manageTasks) ?? false)
                      ActionTile(
                        icon: Icons.add_task,
                        label: l10n.tileCreateTask,
                        onTap: () => context.push('/groups/$groupId/tasks'),
                      ),
                    if (perms?.can(GroupPermission.schedule) ?? false)
                      ActionTile(
                        icon: Icons.edit_calendar_outlined,
                        label: l10n.tileScheduling,
                        onTap: () =>
                            context.push('/groups/$groupId/schedules/new'),
                      ),
                    ActionTile(
                      icon: Icons.event_note_outlined,
                      label: l10n.tileViewSchedule,
                      onTap: () => context.push('/groups/$groupId/schedules'),
                    ),
                    if (canManage)
                      ActionTile(
                        icon: Icons.person_add_alt_1,
                        label: l10n.tileAddMember,
                        onTap: () => context.push('/groups/$groupId/invite'),
                      ),
                    if (canSettings)
                      ActionTile(
                        icon: Icons.settings_outlined,
                        label: l10n.settingsGroupMenu,
                        onTap: () => context.push('/groups/$groupId/settings'),
                      ),
                  ],
                ),
                ActionSection(
                  title: l10n.sectionMore,
                  tiles: [
                    ActionTile(
                      icon: Icons.military_tech_outlined,
                      label: l10n.rolesTitle,
                      onTap: () => context.push('/groups/$groupId/roles'),
                    ),
                    if (canManage)
                      ActionTile(
                        icon: Icons.qr_code_2,
                        label: l10n.groupInviteLink,
                        onTap: () =>
                            context.push('/groups/$groupId/invite-link'),
                      ),
                    if (canManage)
                      ActionTile(
                        icon: Icons.how_to_reg_outlined,
                        label: l10n.groupJoinRequests,
                        badge: ref
                            .watch(joinRequestsProvider(groupId))
                            .valueOrNull
                            ?.length,
                        onTap: () => context.push('/groups/$groupId/requests'),
                      ),
                    if (group.isAdmin && group.communityId == null)
                      ActionTile(
                        icon: Icons.apartment,
                        label: l10n.joinCommunity,
                        onTap: () =>
                            context.push('/groups/$groupId/join-community'),
                      ),
                    if (group.isAdmin && group.communityId != null)
                      ActionTile(
                        icon: Icons.logout,
                        label: l10n.leaveCommunity,
                        onTap: () => _leaveCommunity(context, ref, group),
                      ),
                  ],
                ),
                ActionSection(
                  title: l10n.sectionMore2,
                  tiles: [
                    ActionTile(
                      icon: Icons.health_and_safety_outlined,
                      label: l10n.tileMyStatus,
                      onTap: () => context.push('/groups/$groupId/my-status'),
                    ),
                    if (perms?.can(GroupPermission.handleRequests) ?? false)
                      ActionTile(
                        icon: Icons.inbox_outlined,
                        label: l10n.tileRequests,
                        badge: ref
                            .watch(pendingRequestCountProvider(groupId))
                            .valueOrNull,
                        onTap: () =>
                            context.push('/groups/$groupId/handle-requests'),
                      ),
                    if (perms?.can(GroupPermission.viewStats) ?? false)
                      ActionTile(
                        icon: Icons.bar_chart,
                        label: l10n.tileStats,
                        onTap: () => context.push('/groups/$groupId/stats'),
                      ),
                    ActionTile(
                      icon: Icons.query_stats,
                      label: l10n.tileMyStats,
                      onTap: () =>
                          context.push('/groups/$groupId/stats/${myId ?? ''}'),
                    ),
                    ActionTile(
                      icon: Icons.swap_horiz,
                      label: l10n.tileSwaps,
                      onTap: () => context.push('/groups/$groupId/swaps'),
                    ),
                    if ((perms?.can(GroupPermission.jointSchedule) ?? false) &&
                        group.communityId != null)
                      ActionTile(
                        icon: Icons.handshake_outlined,
                        label: l10n.tileJoinCode,
                        onTap: () => context.push('/groups/$groupId/join-code'),
                      ),
                  ],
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
                          subtitle: _memberSubtitleWithSwitch(
                            context,
                            ref,
                            m,
                            groupId,
                            canManage,
                          ),
                          trailing: m.isAdmin
                              ? Chip(
                                  label: Text(l10n.groupAdminLabel),
                                  visualDensity: VisualDensity.compact,
                                )
                              : (m.userId != myId &&
                                    (canManage || canRoles || group.isAdmin) &&
                                    perms != null)
                              ? PopupMenuButton<String>(
                                  onSelected: (value) async {
                                    if (value == 'message') {
                                      try {
                                        final id = await ref
                                            .read(chatApiProvider)
                                            .directConversation(m.userId);
                                        if (context.mounted) {
                                          context.push('/chat/$id');
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          showError(context, e);
                                        }
                                      }
                                    } else if (value == 'admin') {
                                      _transfer(context, ref, m);
                                    } else if (value == 'role') {
                                      showMemberRoleSheet(
                                        context,
                                        groupId: groupId,
                                        member: m,
                                        permissions: perms,
                                      );
                                    } else {
                                      _remove(context, ref, m);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'message',
                                      child: Text(l10n.chatMessageMember),
                                    ),
                                    if (canRoles || canManage)
                                      PopupMenuItem(
                                        value: 'role',
                                        child: Text(l10n.memberSetRole),
                                      ),
                                    if (group.isAdmin)
                                      PopupMenuItem(
                                        value: 'admin',
                                        child: Text(l10n.groupTransferAdmin),
                                      ),
                                    if (canManage)
                                      PopupMenuItem(
                                        value: 'remove',
                                        child: Text(l10n.groupRemoveMember),
                                      ),
                                  ],
                                )
                              : null,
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

/// The role line, the "not scheduled" note, and for people who manage members a switch that
/// puts the member on or off the scheduling lists.
Widget? _memberSubtitleWithSwitch(
  BuildContext context,
  WidgetRef ref,
  GroupMemberView m,
  String groupId,
  bool canManage,
) {
  final l10n = AppLocalizations.of(context);
  final base = _memberSubtitle(m);
  if (!canManage && m.schedulable) return base;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ?base,
      if (!canManage)
        Text(l10n.memberNotScheduled)
      else
        Row(
          children: [
            Expanded(child: Text(l10n.memberCanBeScheduled)),
            Switch(
              key: Key('schedulable-${m.userId}'),
              value: m.schedulable,
              onChanged: (on) async {
                try {
                  await ref
                      .read(supabaseClientProvider)
                      .rpc(
                        'set_member_schedulable',
                        params: {
                          'p_group': groupId,
                          'p_user': m.userId,
                          'p_value': on,
                        },
                      );
                  ref.invalidate(groupMembersProvider(groupId));
                } catch (e) {
                  if (context.mounted) showError(context, e);
                }
              },
            ),
          ],
        ),
    ],
  );
}
