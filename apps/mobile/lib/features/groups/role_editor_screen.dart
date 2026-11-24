import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import 'group_widgets.dart';
import 'groups_api.dart';
import 'groups_models.dart';
import 'permissions.dart';

/// Create or edit a leader role: name, rank and responsibilities in plain words.
class RoleEditorScreen extends ConsumerStatefulWidget {
  const RoleEditorScreen({super.key, required this.groupId, this.roleId});

  final String groupId;

  /// Null when creating a new role.
  final String? roleId;

  @override
  ConsumerState<RoleEditorScreen> createState() => _RoleEditorScreenState();
}

class _RoleEditorScreenState extends ConsumerState<RoleEditorScreen> {
  final _name = TextEditingController();
  final _rank = TextEditingController(text: '1');
  final _selected = <String>{};
  String? _nameError;
  String? _rankError;
  bool _loaded = false;
  bool _saving = false;

  bool get _editing => widget.roleId != null;

  @override
  void dispose() {
    _name.dispose();
    _rank.dispose();
    super.dispose();
  }

  void _load(RoleView role) {
    if (_loaded) return;
    _loaded = true;
    _name.text = role.name;
    _rank.text = '${role.rank}';
    _selected
      ..clear()
      ..addAll(role.permissions);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final rank = int.tryParse(_rank.text.trim());
    setState(() {
      _nameError = _name.text.trim().isEmpty ? l10n.roleNameRequired : null;
      _rankError = (rank == null || rank < 1 || rank > 99)
          ? l10n.roleRankInvalid
          : null;
    });
    if (_nameError != null || _rankError != null) return;

    setState(() => _saving = true);
    final api = ref.read(groupsApiProvider);
    final permissions = _selected.toList()..sort();
    try {
      if (_editing) {
        await api.updateRole(
          widget.roleId!,
          name: _name.text,
          rank: rank!,
          permissions: permissions,
        );
      } else {
        await api.createRole(
          widget.groupId,
          name: _name.text,
          rank: rank!,
          permissions: permissions,
        );
      }
      ref.invalidate(rolesProvider(widget.groupId));
      ref.invalidate(groupMembersProvider(widget.groupId));
      ref.invalidate(permissionsProvider(widget.groupId));
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(RoleView role) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.roleDeleteTitle(role.name),
      body: l10n.roleDeleteBody,
      confirmLabel: l10n.roleDelete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(groupsApiProvider).deleteRole(role.id);
      ref.invalidate(rolesProvider(widget.groupId));
      ref.invalidate(groupMembersProvider(widget.groupId));
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final roles = ref.watch(rolesProvider(widget.groupId));
    final mine = ref.watch(permissionsProvider(widget.groupId)).valueOrNull;

    RoleView? existing;
    if (_editing) {
      existing = roles.valueOrNull
          ?.where((r) => r.id == widget.roleId)
          .firstOrNull;
      if (existing != null) _load(existing);
    }

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? l10n.roleEdit : l10n.roleNew)),
      body: (_editing && existing == null && !roles.hasError)
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                TextField(
                  controller: _name,
                  maxLength: 60,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: l10n.roleName,
                    errorText: _nameError,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _rank,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.roleRank,
                    errorText: _rankError,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.roleResponsibilities,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final p in GroupPermission.all)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _selected.contains(p),
                    // Leaders can only hand out what they hold themselves.
                    onChanged: (mine?.can(p) ?? false) || _selected.contains(p)
                        ? (v) => setState(() {
                            if (v == true) {
                              _selected.add(p);
                            } else {
                              _selected.remove(p);
                            }
                          })
                        : null,
                    title: Text(permissionLabel(l10n, p)),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(l10n.roleSave),
                ),
                if (existing != null) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => _delete(existing!),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    child: Text(l10n.roleDelete),
                  ),
                ],
              ],
            ),
    );
  }
}
