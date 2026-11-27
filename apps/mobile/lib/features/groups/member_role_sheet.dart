import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import 'group_widgets.dart';
import 'groups_api.dart';
import 'groups_models.dart';
import 'permissions.dart';

/// Bottom sheet to give a member a leader role, a rank/title and qualification tags.
/// Each part is shown only if the user holds the matching permission.
Future<void> showMemberRoleSheet(
  BuildContext context, {
  required String groupId,
  required GroupMemberView member,
  required GroupPermissions permissions,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _MemberRoleSheet(
      groupId: groupId,
      member: member,
      permissions: permissions,
    ),
  );
}

class _MemberRoleSheet extends ConsumerStatefulWidget {
  const _MemberRoleSheet({
    required this.groupId,
    required this.member,
    required this.permissions,
  });

  final String groupId;
  final GroupMemberView member;
  final GroupPermissions permissions;

  @override
  ConsumerState<_MemberRoleSheet> createState() => _MemberRoleSheetState();
}

class _MemberRoleSheetState extends ConsumerState<_MemberRoleSheet> {
  late String? _roleId = widget.member.roleId;
  late final _rank = TextEditingController(text: widget.member.rankTitle ?? '');
  late final _tags = TextEditingController(
    text: widget.member.qualificationTags.join(', '),
  );
  bool _saving = false;

  @override
  void dispose() {
    _rank.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final api = ref.read(groupsApiProvider);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      if (widget.permissions.canManageRoles &&
          _roleId != widget.member.roleId) {
        await api.assignRole(widget.groupId, widget.member.userId, _roleId);
      }
      if (widget.permissions.canManageMembers) {
        await api.setMemberDetails(
          widget.groupId,
          widget.member.userId,
          rankTitle: _rank.text,
          tags: _tags.text.split(','),
        );
      }
      ref.invalidate(groupMembersProvider(widget.groupId));
      ref.invalidate(rolesProvider(widget.groupId));
      messenger.showSnackBar(SnackBar(content: Text(l10n.memberSaved)));
      navigator.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final roles = ref.watch(rolesProvider(widget.groupId)).valueOrNull ?? [];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${l10n.memberSetRole}: ${widget.member.displayName}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            if (widget.permissions.canManageRoles) ...[
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: roles.any((r) => r.id == _roleId)
                    ? _roleId
                    : null,
                decoration: InputDecoration(labelText: l10n.memberRole),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(l10n.memberNoRole),
                  ),
                  for (final r in roles)
                    DropdownMenuItem<String?>(
                      value: r.id,
                      child: Text('${r.name} (${l10n.roleRankLabel(r.rank)})'),
                    ),
                ],
                onChanged: (v) => setState(() => _roleId = v),
              ),
              const SizedBox(height: 16),
            ],
            if (widget.permissions.canManageMembers) ...[
              TextField(
                controller: _rank,
                maxLength: 60,
                decoration: InputDecoration(labelText: l10n.memberRankTitle),
              ),
              TextField(
                controller: _tags,
                decoration: InputDecoration(labelText: l10n.memberTags),
              ),
              const SizedBox(height: 16),
            ],
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(l10n.memberSave),
            ),
          ],
        ),
      ),
    );
  }
}
