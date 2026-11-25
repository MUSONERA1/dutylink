import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import 'group_widgets.dart';
import 'groups_api.dart';

/// "Leaders & roles": the group's leader roles ordered by rank (1 first).
class RolesScreen extends ConsumerWidget {
  const RolesScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final roles = ref.watch(rolesProvider(groupId));
    final canManage =
        ref.watch(permissionsProvider(groupId)).valueOrNull?.canManageRoles ??
        false;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.rolesTitle)),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => context.push('/groups/$groupId/roles/new'),
              icon: const Icon(Icons.add),
              label: Text(l10n.roleNew),
            )
          : null,
      body: roles.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (list) => list.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l10n.rolesEmpty, textAlign: TextAlign.center),
                ),
              )
            : ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = list[i];
                  return ListTile(
                    leading: CircleAvatar(child: Text('${r.rank}')),
                    title: Text(r.name),
                    subtitle: Text(
                      '${l10n.roleResponsibilityCount(r.permissions.length)} · '
                      '${l10n.roleMembers(r.memberCount)}',
                    ),
                    trailing: canManage
                        ? const Icon(Icons.chevron_right)
                        : null,
                    onTap: canManage
                        ? () => context.push('/groups/$groupId/roles/${r.id}')
                        : null,
                  );
                },
              ),
      ),
    );
  }
}
