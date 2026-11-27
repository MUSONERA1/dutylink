import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app/theme.dart';

import '../../core/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../chat/chat_api.dart';
import '../profile/avatar_view.dart';
import '../profile/profile.dart';
import 'group_widgets.dart';
import 'groups_api.dart';
import 'member_role_sheet.dart';
import 'permissions.dart';

/// What the server says about one member (the phone number only comes for the people who
/// manage members, and for the person themself).
class MemberProfile {
  const MemberProfile({
    required this.userId,
    required this.name,
    required this.status,
    required this.isAdmin,
    required this.schedulable,
    this.username,
    this.photoPath,
    this.about,
    this.phone,
    this.roleName,
    this.rankTitle,
    this.tags = const [],
  });

  factory MemberProfile.fromJson(Map<String, dynamic> j) => MemberProfile(
    userId: j['user_id'] as String,
    name: j['display_name'] as String,
    username: j['username'] as String?,
    photoPath: j['photo_url'] as String?,
    about: j['about'] as String?,
    phone: j['phone'] as String?,
    roleName: j['role_name'] as String?,
    rankTitle: j['rank_title'] as String?,
    tags: ((j['qualification_tags'] as List?) ?? const []).cast<String>(),
    isAdmin: (j['is_admin'] as bool?) ?? false,
    status: (j['status'] as String?) ?? 'ACTIVE',
    schedulable: (j['schedulable'] as bool?) ?? true,
  );

  final String userId;
  final String name;
  final String? username;
  final String? photoPath;
  final String? about;
  final String? phone;
  final String? roleName;
  final String? rankTitle;
  final List<String> tags;
  final bool isAdmin;
  final String status;
  final bool schedulable;

  bool get disabled => status == 'DISABLED';
}

/// The server calls behind the member screen.
abstract class MemberProfileApi {
  Future<MemberProfile> profile(String groupId, String userId);
  Future<void> setEnabled(String groupId, String userId, bool enabled);
  Future<void> setSchedulable(String groupId, String userId, bool value);
}

class SupabaseMemberProfileApi implements MemberProfileApi {
  SupabaseMemberProfileApi(this._client);

  final SupabaseClient _client;

  @override
  Future<MemberProfile> profile(String groupId, String userId) async =>
      MemberProfile.fromJson(
        await _client.rpc(
              'get_member_profile',
              params: {'p_group': groupId, 'p_user': userId},
            )
            as Map<String, dynamic>,
      );

  @override
  Future<void> setEnabled(String groupId, String userId, bool enabled) async {
    await _client.rpc(
      'set_member_enabled',
      params: {'p_group': groupId, 'p_user': userId, 'p_enabled': enabled},
    );
  }

  @override
  Future<void> setSchedulable(String groupId, String userId, bool value) async {
    await _client.rpc(
      'set_member_schedulable',
      params: {'p_group': groupId, 'p_user': userId, 'p_value': value},
    );
  }
}

final memberProfileApiProvider = Provider<MemberProfileApi>(
  (ref) => SupabaseMemberProfileApi(ref.watch(supabaseClientProvider)),
);

final memberProfileProvider = FutureProvider.autoDispose
    .family<MemberProfile, ({String groupId, String userId})>(
      (ref, key) =>
          ref.watch(memberProfileApiProvider).profile(key.groupId, key.userId),
    );

/// One member: picture, name, phone number, role and the things a manager can do: make admin,
/// disable or enable, remove, and switch scheduling on or off.
class MemberProfileScreen extends ConsumerWidget {
  const MemberProfileScreen({
    super.key,
    required this.groupId,
    required this.userId,
  });

  final String groupId;
  final String userId;

  /// The role every co-admin holds: all the responsibilities of a group, created the first time
  /// someone is made admin.
  static const adminRoleName = 'Admin';

  Future<void> _setAdminRole(
    WidgetRef ref,
    String userId, {
    required bool make,
  }) async {
    final api = ref.read(groupsApiProvider);
    if (!make) {
      await api.assignRole(groupId, userId, null);
      return;
    }
    final roles = await api.roles(groupId);
    final existing = roles
        .where(
          (r) =>
              r.name == adminRoleName &&
              r.permissions.length >= GroupPermission.all.length,
        )
        .firstOrNull;
    final roleId =
        existing?.id ??
        await api.createRole(
          groupId,
          name: adminRoleName,
          rank: 1,
          permissions: GroupPermission.all,
        );
    await api.assignRole(groupId, userId, roleId);
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action, {
    bool leave = false,
  }) async {
    try {
      await action();
      ref.invalidate(memberProfileProvider((groupId: groupId, userId: userId)));
      ref.invalidate(groupMembersProvider(groupId));
      ref.invalidate(myGroupsProvider);
      if (leave && context.mounted) context.pop();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(
      memberProfileProvider((groupId: groupId, userId: userId)),
    );
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    final canManage = perms?.canManageMembers ?? false;
    final me = ref.watch(profileProvider).valueOrNull?.id;
    final group = ref
        .watch(myGroupsProvider)
        .valueOrNull
        ?.where((g) => g.id == groupId)
        .firstOrNull;
    final iAmAdmin = group?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.memberProfileTitle)),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (p) {
          final isMe = p.userId == me;
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(
              memberProfileProvider((groupId: groupId, userId: userId)).future,
            ),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Center(
                  child: AvatarView(
                    name: p.name,
                    photoPath: p.photoPath,
                    radius: 56,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  p.name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (p.username != null)
                  Text(
                    '@${p.username}',
                    key: const Key('member-username'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                if (p.isAdmin || p.disabled)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        if (p.isAdmin) Chip(label: Text(l10n.groupAdminLabel)),
                        if (p.disabled)
                          Chip(
                            key: const Key('disabled-chip'),
                            avatar: const Icon(Icons.block, size: 18),
                            label: Text(l10n.memberDisabled),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                if (p.phone != null)
                  ListTile(
                    key: const Key('member-phone'),
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(p.phone!),
                    subtitle: Text(l10n.memberPhone),
                    trailing: IconButton(
                      tooltip: l10n.copy,
                      icon: const Icon(Icons.copy),
                      onPressed: () =>
                          Clipboard.setData(ClipboardData(text: p.phone!)),
                    ),
                  ),
                if (p.roleName != null || p.rankTitle != null)
                  ListTile(
                    leading: const Icon(Icons.military_tech_outlined),
                    title: Text(
                      [
                        if (p.roleName != null) p.roleName!,
                        if (p.rankTitle != null) p.rankTitle!,
                      ].join(' · '),
                    ),
                  ),
                if (p.tags.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.sell_outlined),
                    title: Text(p.tags.join(', ')),
                  ),
                if (p.about != null)
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(p.about!),
                  ),
                const Divider(height: 32),
                if (!isMe && !p.disabled)
                  OutlinedButton.icon(
                    style: compactButton,
                    key: const Key('member-message'),
                    onPressed: () async {
                      try {
                        final id = await ref
                            .read(chatApiProvider)
                            .directConversation(p.userId);
                        if (context.mounted) context.push('/chat/$id');
                      } catch (e) {
                        if (context.mounted) showError(context, e);
                      }
                    },
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(l10n.chatMessageMember),
                  ),
                if (canManage && !isMe && !p.isAdmin) ...[
                  const SizedBox(height: 12),
                  SwitchListTile(
                    key: const Key('member-enabled'),
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      p.disabled ? Icons.block : Icons.check_circle,
                    ),
                    title: Text(l10n.memberEnabled),
                    subtitle: Text(
                      p.disabled
                          ? l10n.memberDisabledHelp
                          : l10n.memberEnabledHelp,
                    ),
                    value: !p.disabled,
                    onChanged: (on) async {
                      if (!on) {
                        final ok = await confirm(
                          context,
                          title: l10n.memberDisableTitle(p.name),
                          body: l10n.memberDisableBody,
                          confirmLabel: l10n.memberDisable,
                          destructive: true,
                        );
                        if (!ok || !context.mounted) return;
                      }
                      await _run(
                        context,
                        ref,
                        () => ref
                            .read(memberProfileApiProvider)
                            .setEnabled(groupId, p.userId, on),
                      );
                    },
                  ),
                  if (!p.disabled &&
                      (perms?.canManageRoles == true || canManage))
                    ListTile(
                      key: const Key('member-role'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.military_tech_outlined),
                      title: Text(l10n.memberSetRole),
                      onTap: () async {
                        final all = await ref.read(
                          groupMembersProvider(groupId).future,
                        );
                        final member = all
                            .where((m) => m.userId == p.userId)
                            .firstOrNull;
                        if (member == null || perms == null) return;
                        if (!context.mounted) return;
                        showMemberRoleSheet(
                          context,
                          groupId: groupId,
                          member: member,
                          permissions: perms,
                        );
                      },
                    ),
                  if (!p.disabled)
                    SwitchListTile(
                      key: const Key('member-schedulable'),
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.event_available_outlined),
                      title: Text(l10n.memberCanBeScheduled),
                      value: p.schedulable,
                      onChanged: (on) => _run(
                        context,
                        ref,
                        () => ref
                            .read(memberProfileApiProvider)
                            .setSchedulable(groupId, p.userId, on),
                      ),
                    ),
                  if (!p.isAdmin &&
                      !p.disabled &&
                      (perms?.canManageRoles ?? false))
                    ListTile(
                      key: const Key('member-admin-role'),
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        p.roleName == adminRoleName
                            ? Icons.remove_moderator_outlined
                            : Icons.admin_panel_settings_outlined,
                      ),
                      title: Text(
                        p.roleName == adminRoleName
                            ? l10n.memberRemoveAdminRole
                            : l10n.memberMakeAdmin,
                      ),
                      subtitle: p.roleName == adminRoleName
                          ? null
                          : Text(l10n.memberMakeAdminHelp),
                      onTap: () => _run(
                        context,
                        ref,
                        () => _setAdminRole(
                          ref,
                          p.userId,
                          make: p.roleName != adminRoleName,
                        ),
                      ),
                    ),
                  if (iAmAdmin && !p.disabled)
                    ListTile(
                      key: const Key('member-make-admin'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.admin_panel_settings_outlined),
                      title: Text(l10n.memberHandOver),
                      onTap: () async {
                        final ok = await confirm(
                          context,
                          title: l10n.groupTransferTitle(p.name),
                          body: l10n.groupTransferBody,
                          confirmLabel: l10n.groupTransferConfirm,
                        );
                        if (!ok || !context.mounted) return;
                        await _run(
                          context,
                          ref,
                          () => ref
                              .read(groupsApiProvider)
                              .transferAdmin(groupId, p.userId),
                        );
                      },
                    ),
                  ListTile(
                    key: const Key('member-remove'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.person_remove_outlined,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: Text(
                      l10n.groupRemoveMember,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    onTap: () async {
                      final ok = await confirm(
                        context,
                        title: l10n.groupRemoveTitle(p.name),
                        body: l10n.groupRemoveBody,
                        confirmLabel: l10n.groupRemoveConfirm,
                        destructive: true,
                      );
                      if (!ok || !context.mounted) return;
                      await _run(
                        context,
                        ref,
                        () => ref
                            .read(groupsApiProvider)
                            .removeMember(groupId, p.userId),
                        leave: true,
                      );
                    },
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
