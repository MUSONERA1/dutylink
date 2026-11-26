import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/permissions.dart';
import 'duties_api.dart';
import 'duties_models.dart';

/// Colours a duty can be shown in (navy first, matching the app).
const dutyColors = <String>[
  '#1B3168',
  '#2E7D32',
  '#C62828',
  '#EF6C00',
  '#6A1B9A',
  '#00838F',
  '#5D4037',
  '#455A64',
];

Color colorFromHex(String hex) {
  final v = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return Color(0xFF000000 | (v ?? 0x1B3168));
}

/// The saved duties of a group. A duty is created once and reused by every schedule.
class DutiesScreen extends ConsumerWidget {
  const DutiesScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tree = ref.watch(dutyTreeProvider(groupId));
    final canEdit =
        ref
            .watch(permissionsProvider(groupId))
            .valueOrNull
            ?.can(GroupPermission.manageDuties) ??
        false;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tileDuties)),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => showDutyDialog(context, ref, groupId: groupId),
              icon: const Icon(Icons.add),
              label: Text(l10n.dutyNew),
            )
          : null,
      body: tree.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (duties) {
          if (duties.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  canEdit ? l10n.dutiesEmptyAdmin : l10n.dutiesEmpty,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async =>
                ref.refresh(dutyTreeProvider(groupId).future),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                for (final d in duties)
                  ListTile(
                    key: ValueKey('duty-${d.id}'),
                    leading: CircleAvatar(
                      backgroundColor: colorFromHex(d.color),
                      child: const Icon(
                        Icons.assignment_outlined,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(d.name),
                    subtitle: Text(
                      [
                        l10n.dutyPostCount(d.posts.length),
                        if (!d.enabled) l10n.dutyDisabled,
                        if (d.isJoint) l10n.dutyJoint,
                      ].join(' · '),
                    ),
                    trailing: canEdit
                        ? Switch(
                            value: d.enabled,
                            onChanged: (v) async {
                              try {
                                await ref
                                    .read(dutiesApiProvider)
                                    .setDutyEnabled(d.id, v);
                                ref.invalidate(dutyTreeProvider(groupId));
                              } catch (e) {
                                if (context.mounted) showError(context, e);
                              }
                            },
                          )
                        : const Icon(Icons.chevron_right),
                    onTap: () =>
                        context.push('/groups/$groupId/duties/${d.id}'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Create (or, with [existing], edit) a duty: name, colour and an optional date range.
Future<void> showDutyDialog(
  BuildContext context,
  WidgetRef ref, {
  required String groupId,
  DutyView? existing,
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => _DutyDialog(groupId: groupId, existing: existing),
  );
}

class _DutyDialog extends ConsumerStatefulWidget {
  const _DutyDialog({required this.groupId, this.existing});

  final String groupId;
  final DutyView? existing;

  @override
  ConsumerState<_DutyDialog> createState() => _DutyDialogState();
}

class _DutyDialogState extends ConsumerState<_DutyDialog> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _description = TextEditingController(
    text: widget.existing?.description,
  );
  late String _color = widget.existing?.color ?? dutyColors.first;
  late DateTime? _start = widget.existing?.startDate;
  late DateTime? _end = widget.existing?.endDate;
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime? initial) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    return d == null ? null : DateTime.utc(d.year, d.month, d.day);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = l10n.dutyNameRequired);
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    final api = ref.read(dutiesApiProvider);
    final description = _description.text.trim().isEmpty
        ? null
        : _description.text.trim();
    try {
      if (widget.existing == null) {
        await api.createDuty(
          widget.groupId,
          name: _name.text.trim(),
          description: description,
          color: _color,
          start: _start,
          end: _end,
        );
      } else {
        await api.updateDuty(
          widget.existing!.id,
          name: _name.text.trim(),
          description: description,
          color: _color,
          start: _start,
          end: _end,
        );
      }
      ref.invalidate(dutyTreeProvider(widget.groupId));
      if (mounted) Navigator.of(context).pop();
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
    final fmt = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    return AlertDialog(
      title: Text(widget.existing == null ? l10n.dutyNew : l10n.dutyEdit),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('duty-name'),
              controller: _name,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: l10n.dutyName,
                errorText: _nameError,
              ),
            ),
            TextField(
              controller: _description,
              maxLines: 2,
              decoration: InputDecoration(labelText: l10n.dutyDescription),
            ),
            const SizedBox(height: 12),
            Text(l10n.dutyColor, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final c in dutyColors)
                  GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: colorFromHex(c),
                      child: _color == c
                          ? const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 18,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.dutyFrom),
              subtitle: Text(
                _start == null ? l10n.dutyAnyTime : fmt.format(_start!),
              ),
              trailing: _start == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _start = null),
                    ),
              onTap: () async {
                final d = await _pick(_start);
                if (d != null) setState(() => _start = d);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.dutyUntil),
              subtitle: Text(
                _end == null ? l10n.routineNoEnd : fmt.format(_end!),
              ),
              trailing: _end == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _end = null),
                    ),
              onTap: () async {
                final d = await _pick(_end ?? _start);
                if (d != null) setState(() => _end = d);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('duty-save'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// A short "08:00-16:00 (ends next day)" description of a shift.
String shiftTimes(AppLocalizations l10n, ShiftView s) =>
    '${s.startTime}–${s.endTime}${s.crossesMidnight ? ' ${l10n.shiftEndsNextDay}' : ''}';
