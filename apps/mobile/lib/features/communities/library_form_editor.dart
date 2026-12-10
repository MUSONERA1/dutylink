import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../requests/form_designer.dart';
import '../requests/my_status_screen.dart' show showRequestForm;
import 'library_api.dart';
import 'library_screens.dart' show GroupChooser;

/// A form the community admin makes once and gives to the groups chosen. Each group gets its own
/// copy, which its admin manages (who confirms it, open or closed); a change here reaches the copies.
class LibraryFormEditor extends ConsumerStatefulWidget {
  const LibraryFormEditor({super.key, required this.communityId, this.item});

  final String communityId;
  final LibraryItem? item;

  @override
  ConsumerState<LibraryFormEditor> createState() => _LibraryFormEditorState();
}

class _LibraryFormEditorState extends ConsumerState<LibraryFormEditor> {
  late final _draft = FormDraft(
    name: widget.item?.title ?? '',
    description: widget.item?.template['description'] as String?,
    asksDates: (widget.item?.template['asks_dates'] as bool?) ?? true,
    blocks: (widget.item?.template['makes_unavailable'] as bool?) ?? false,
    fields: widget.item?.formFields ?? const [],
  );
  final _groups = <String>{};
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_draft.name.text.trim().isEmpty) {
      setState(() => _error = l10n.requestTypeNameRequired);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final api = ref.read(libraryApiProvider);
    try {
      if (widget.item == null) {
        await api.createForm(
          widget.communityId,
          title: _draft.name.text.trim(),
          description: _draft.descriptionOrNull,
          asksDates: _draft.asksDates,
          makesUnavailable: _draft.takesOffDuty,
          fields: _draft.fields,
          groupIds: _groups.toList(),
        );
      } else {
        await api.updateForm(
          widget.item!.id,
          title: _draft.name.text.trim(),
          description: _draft.descriptionOrNull,
          asksDates: _draft.asksDates,
          makesUnavailable: _draft.takesOffDuty,
          fields: _draft.fields,
        );
      }
      ref.invalidate(libraryItemsProvider(widget.communityId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.item == null ? l10n.libraryFormSent : l10n.librarySaved,
            ),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.item == null ? l10n.libraryNewForm : l10n.libraryEditTitle,
        ),
        actions: [
          IconButton(
            key: const Key('form-preview'),
            tooltip: l10n.formPreview,
            icon: const Icon(Icons.visibility_outlined),
            onPressed: () => showRequestForm(
              context,
              ref,
              groupId: '',
              type: _draft.preview(),
              onDone: () {},
              preview: true,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.libraryFormHelp,
            style: text.bodySmall?.copyWith(color: textMuted),
          ),
          const SizedBox(height: 12),
          FormDesigner(draft: _draft, nameError: _error),
          if (widget.item == null) ...[
            const Divider(height: 32),
            Text(l10n.libraryGiveToOptional, style: text.titleMedium),
            GroupChooser(
              communityId: widget.communityId,
              chosen: _groups,
              onChanged: (g) => setState(
                () => _groups
                  ..clear()
                  ..addAll(g),
              ),
            ),
          ] else if (widget.item!.groups.isNotEmpty) ...[
            const Divider(height: 32),
            Text(l10n.libraryGivenTo, style: text.titleMedium),
            Wrap(
              spacing: 6,
              children: [
                for (final g in widget.item!.groups) Chip(label: Text(g.name)),
              ],
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('library-form-save'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(
                widget.item == null ? l10n.librarySend : l10n.librarySave,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
