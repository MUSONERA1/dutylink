import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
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
            return ListView(
              children: [
                EmptyState(
                  key: const Key('duties-empty'),
                  icon: Icons.assignment_outlined,
                  title: canEdit ? l10n.dutiesEmptyAdmin : l10n.dutiesEmpty,
                  body: canEdit ? l10n.dutiesSteps : null,
                ),
              ],
            );
          }
          return RefreshIndicator(
            onRefresh: () async =>
                ref.refresh(dutyTreeProvider(groupId).future),
            child: Readable(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  Space.l,
                  Space.m,
                  Space.l,
                  96,
                ),
                children: [
                  for (final d in duties)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.m),
                      child: _DutyCard(
                        key: ValueKey('duty-${d.id}'),
                        duty: d,
                        groupId: groupId,
                        canEdit: canEdit,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A duty at a glance: its colour, its posts, how many shifts and people a day it needs, whether it
/// is running; tap to open it, or go straight to making a schedule of it.
class _DutyCard extends ConsumerWidget {
  const _DutyCard({
    super.key,
    required this.duty,
    required this.groupId,
    required this.canEdit,
  });

  final DutyView duty;
  final String groupId;
  final bool canEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final d = duty;
    final shifts = d.posts.fold(0, (n, p) => n + p.shifts.length);
    final people = d.posts.fold(0, (n, p) => n + p.totalManpower);
    Widget stat(IconData icon, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: textMuted),
        const SizedBox(width: 4),
        Text(label, style: text.bodySmall),
      ],
    );
    return SurfaceCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push('/groups/$groupId/duties/${d.id}'),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: colorFromHex(d.color)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.l,
                  Space.m,
                  Space.s,
                  Space.s,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            d.name,
                            style: text.titleMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Who can pause it sees that on its switch below.
                        if (!d.enabled && !canEdit)
                          Pill(label: l10n.dutyDisabled, tone: Tone.warn),
                        if (d.isJoint) ...[
                          const SizedBox(width: Space.xs),
                          Pill(label: l10n.dutyJoint, tone: Tone.brand),
                        ],
                      ],
                    ),
                    const SizedBox(height: Space.s),
                    Wrap(
                      spacing: Space.m,
                      runSpacing: Space.xs,
                      children: [
                        stat(
                          Icons.place_outlined,
                          l10n.dutyPostCount(d.posts.length),
                        ),
                        stat(Icons.schedule, l10n.dutyShiftCount(shifts)),
                        stat(
                          Icons.groups_outlined,
                          l10n.dutyPeopleADay(people),
                        ),
                      ],
                    ),
                    if (d.posts.isNotEmpty) ...[
                      const SizedBox(height: Space.s),
                      Text(
                        d.posts.map((p) => p.name).join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium,
                      ),
                    ],
                    if (canEdit) ...[
                      const SizedBox(height: Space.xs),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: Space.s,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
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
                              ),
                              const SizedBox(width: Space.xs),
                              Text(
                                d.enabled ? l10n.dutyRunning : l10n.dutyPaused,
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                          if (d.enabled && d.posts.isNotEmpty)
                            TextButton.icon(
                              key: Key('duty-schedule-${d.id}'),
                              onPressed: () => context.push(
                                '/groups/$groupId/schedules/new',
                              ),
                              icon: const Icon(Icons.calendar_month, size: 18),
                              label: Text(l10n.dutyMakeSchedule),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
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
  // A duty has no dates of its own: the period is chosen when scheduling it.
  late final DateTime? _start = widget.existing?.startDate;
  late final DateTime? _end = widget.existing?.endDate;
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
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
    return AlertDialog(
      scrollable: true,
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
