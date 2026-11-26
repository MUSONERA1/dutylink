import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../profile/avatar_view.dart';
import 'group_widgets.dart';
import 'groups_api.dart';
import 'groups_models.dart';

/// Everybody in the group. Tap a person for their profile and, for managers, what can be done.
class MembersScreen extends ConsumerWidget {
  const MembersScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final members = ref.watch(groupMembersProvider(groupId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navMembers)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(groupMembersProvider(groupId));
          await ref.read(groupMembersProvider(groupId).future);
        },
        child: members.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(groupErrorMessage(l10n, e))),
              ),
            ],
          ),
          data: (list) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  l10n.groupMembers(list.length),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final m in list) _MemberTile(groupId: groupId, member: m),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.groupId, required this.member});

  final String groupId;
  final GroupMemberView member;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final m = member;
    final parts = [
      if (m.roleName != null) m.roleName!,
      if (m.rankTitle != null) m.rankTitle!,
    ];
    return ListTile(
      key: Key('member-${m.userId}'),
      leading: AvatarView(name: m.displayName, photoPath: m.photoPath),
      title: Text(m.displayName),
      subtitle: parts.isEmpty ? null : Text(parts.join(' · ')),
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
      onTap: () => context.push('/groups/$groupId/members/${m.userId}'),
    );
  }
}
