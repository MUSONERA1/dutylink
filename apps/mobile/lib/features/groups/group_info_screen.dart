import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../profile/avatar_view.dart';
import '../profile/profile.dart';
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
        // Phase 3 replaces this with the permissions provider (MANAGE_MEMBERS).
        final canManage = group.isAdmin;

        return Scaffold(
          appBar: AppBar(title: Text(group.name)),
          body: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    GroupAvatar(
                      name: group.name,
                      photoPath: group.photoPath,
                      radius: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      group.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    if (group.description != null) ...[
                      const SizedBox(height: 8),
                      Text(group.description!, textAlign: TextAlign.center),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      '${l10n.groupMemberCount(group.memberCount)} · ${group.timezone}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (canManage) ...[
                ListTile(
                  leading: const Icon(Icons.person_add_alt_1),
                  title: Text(l10n.groupInviteContacts),
                  onTap: () => context.push('/groups/$groupId/invite'),
                ),
                ListTile(
                  leading: const Icon(Icons.qr_code_2),
                  title: Text(l10n.groupInviteLink),
                  onTap: () => context.push('/groups/$groupId/invite-link'),
                ),
                ListTile(
                  leading: const Icon(Icons.how_to_reg_outlined),
                  title: Text(l10n.groupJoinRequests),
                  trailing: _RequestCount(groupId: groupId),
                  onTap: () => context.push('/groups/$groupId/requests'),
                ),
                const Divider(),
              ],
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
                        subtitle: m.rankTitle != null
                            ? Text(m.rankTitle!)
                            : (m.about != null ? Text(m.about!) : null),
                        trailing: m.isAdmin
                            ? Chip(
                                label: Text(l10n.groupAdminLabel),
                                visualDensity: VisualDensity.compact,
                              )
                            : (group.isAdmin && m.userId != myId)
                            ? PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'admin') {
                                    _transfer(context, ref, m);
                                  } else {
                                    _remove(context, ref, m);
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'admin',
                                    child: Text(l10n.groupTransferAdmin),
                                  ),
                                  PopupMenuItem(
                                    value: 'remove',
                                    child: Text(l10n.groupRemoveMember),
                                  ),
                                ],
                              )
                            : (canManage && m.userId != myId)
                            ? IconButton(
                                tooltip: l10n.groupRemoveMember,
                                onPressed: () => _remove(context, ref, m),
                                icon: const Icon(Icons.person_remove_outlined),
                              )
                            : null,
                      ),
                  ],
                ),
              ),
              const Divider(),
              ListTile(
                leading: Icon(
                  Icons.exit_to_app,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  l10n.groupLeave,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () => _leave(context, ref, group),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}

class _RequestCount extends ConsumerWidget {
  const _RequestCount({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(joinRequestsProvider(groupId)).valueOrNull?.length ?? 0;
    return n == 0 ? const Icon(Icons.chevron_right) : Badge(label: Text('$n'));
  }
}
