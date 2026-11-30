import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'rosters_api.dart';

/// The data of a group's tables: lists of values (meals, rooms, tasks ...) made once, then chosen
/// when filling a table.
class RosterListsScreen extends ConsumerWidget {
  const RosterListsScreen({super.key, required this.groupId});

  final String groupId;

  Future<void> _edit(BuildContext context, WidgetRef ref, RosterList? l) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RosterListEditor(groupId: groupId, existing: l),
      ),
    );
    ref.invalidate(rosterListsProvider(groupId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lists = ref.watch(rosterListsProvider(groupId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tablesData)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        key: const Key('data-new'),
        onPressed: () => _edit(context, ref, null),
        icon: const Icon(Icons.add),
        label: Text(l10n.dataNew),
      ),
      body: lists.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (all) => ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.dataHelp),
            ),
            if (all.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.dataEmpty, textAlign: TextAlign.center),
              ),
            for (final l in all)
              Card(
                key: ValueKey('data-${l.name}'),
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: ListTile(
                  leading: const Icon(Icons.dataset_outlined, color: navy),
                  title: Text(l.name),
                  subtitle: Text(
                    [
                      l.items.take(6).join(', ') +
                          (l.items.length > 6 ? ', …' : ''),
                      l.usedBy.isEmpty
                          ? l10n.dataNotUsed
                          : l10n.dataUsedBy(l.usedBy.join(', ')),
                    ].join('\n'),
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _edit(context, ref, l),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Making or changing a data list: its name and its values, one per line.
class RosterListEditor extends ConsumerStatefulWidget {
  const RosterListEditor({super.key, required this.groupId, this.existing});

  final String groupId;
  final RosterList? existing;

  @override
  ConsumerState<RosterListEditor> createState() => _RosterListEditorState();
}

class _RosterListEditorState extends ConsumerState<RosterListEditor> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _values = TextEditingController(
    text: widget.existing?.items.join('\n'),
  );
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _values.dispose();
    super.dispose();
  }

  List<String> get _items => [
    for (final line in _values.text.split('\n'))
      if (line.trim().isNotEmpty) line.trim(),
  ];

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final items = _items;
    final error = _name.text.trim().isEmpty
        ? l10n.dataNameRequired
        : items.isEmpty
        ? l10n.dataValuesRequired
        : items.map((v) => v.toLowerCase()).toSet().length != items.length
        ? l10n.dataValuesTwice
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await ref
          .read(rostersApiProvider)
          .saveList(
            widget.groupId,
            listId: widget.existing?.id,
            name: _name.text.trim(),
            items: items,
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e);
      }
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.dataDeleteTitle(widget.existing!.name),
      body: l10n.dataDeleteBody,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(rostersApiProvider).deleteList(widget.existing!.id);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = _items.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing?.name ?? l10n.dataNew),
        actions: [
          if (widget.existing != null)
            IconButton(
              key: const Key('data-delete'),
              tooltip: l10n.delete,
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('data-name'),
            controller: _name,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: l10n.dataName,
              hintText: l10n.dataNameHint,
            ),
          ),
          TextField(
            key: const Key('data-values'),
            controller: _values,
            minLines: 6,
            maxLines: 14,
            keyboardType: TextInputType.multiline,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.dataValues,
              hintText: l10n.dataValuesHint,
              helperText: l10n.dataValuesCount(count),
              alignLabelWithHint: true,
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('data-save'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(l10n.settingsSave),
            ),
          ),
        ],
      ),
    );
  }
}
