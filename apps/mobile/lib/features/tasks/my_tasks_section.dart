import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../duties/routine.dart';
import '../groups/group_widgets.dart';
import '../myduties/my_duties_api.dart';
import '../profile/profile.dart';
import 'tasks_api.dart';

/// The "My tasks" part of the My Duties tab: today's and the coming days' task occurrences,
/// overdue ones first and highlighted.
class MyTasksSection extends ConsumerWidget {
  const MyTasksSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(nowProvider);
    final today = DateTime.utc(now.year, now.month, now.day);
    final key = (
      from: isoDay(today.subtract(const Duration(days: 14))),
      to: isoDay(today.add(const Duration(days: 14))),
    );
    final tasks = ref.watch(myTasksProvider(key));
    final locale = Localizations.localeOf(context).toString();
    final fmt = DateFormat.MMMEd(locale);

    return tasks.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (all) {
        // Open ones first (overdue before upcoming), finished ones of today at the end.
        final open = all.where((o) => !o.done).toList()
          ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
        final doneToday = all.where((o) => o.done && o.date == today).toList();
        if (open.isEmpty && doneToday.isEmpty) return const SizedBox.shrink();
        // Days given to me that I have not answered, one card for each task (not one per day).
        final toAccept = open
            .where((o) => !o.accepted && !o.isOverdue)
            .toList();
        final byTask = <String, List<TaskOccurrence>>{};
        for (final o in toAccept) {
          byTask.putIfAbsent(o.taskId, () => []).add(o);
        }
        final shown = open.where((o) => o.accepted || o.isOverdue).toList();
        return Column(
          key: const Key('my-tasks'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (byTask.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  l10n.myTasksNew,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final days in byTask.values)
                Card(
                  key: Key('new-task-${days.first.title}'),
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: ListTile(
                    leading: Icon(Icons.assignment_ind_outlined, color: navy),
                    title: Text(days.first.title),
                    subtitle: Text(
                      [
                        days.length == 1
                            ? fmt.format(days.first.date)
                            : '${fmt.format(days.first.date)} – ${fmt.format(days.last.date)}',
                        l10n.myTaskDays(days.length),
                        days.first.groupName,
                      ].join(' · '),
                    ),
                    trailing: FilledButton(
                      style: compactButton,
                      key: Key('accept-task-${days.first.title}'),
                      onPressed: () async {
                        try {
                          await ref
                              .read(tasksApiProvider)
                              .accept(
                                days.first.taskId,
                                days.first.date,
                                days.last.date,
                              );
                          ref.invalidate(myTasksProvider);
                        } catch (e) {
                          if (context.mounted) showError(context, e);
                        }
                      },
                      child: Text(l10n.taskAccept),
                    ),
                  ),
                ),
            ],
            if (shown.isNotEmpty || doneToday.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  l10n.myTasksTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            for (final o in [...shown, ...doneToday])
              Card(
                key: Key('task-occ-${o.title}-${isoDay(o.date)}'),
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: o.isOverdue ? statusBad : borderSoft,
                    width: o.isOverdue ? 2 : 1,
                  ),
                ),
                child: ListTile(
                  leading: Icon(
                    o.done
                        ? Icons.check_circle
                        : o.isOverdue
                        ? Icons.error_outline
                        : Icons.radio_button_unchecked,
                    color: o.done
                        ? statusOk
                        : o.isOverdue
                        ? statusBad
                        : navy,
                  ),
                  title: Text(
                    o.title,
                    style: TextStyle(
                      decoration: o.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: Text(
                    [
                      o.date == today
                          ? l10n.myDutiesTodayHeading
                          : fmt.format(o.date),
                      l10n.taskDueAt(o.dueLocal),
                      if (o.isOverdue) l10n.taskOverdue,
                      if (!o.accepted && !o.done) l10n.taskWaitingYou,
                      o.groupName,
                    ].join(' · '),
                  ),
                  trailing: !o.accepted && !o.done
                      ? TextButton(
                          key: Key('accept-${o.title}-${isoDay(o.date)}'),
                          onPressed: () async {
                            try {
                              await ref
                                  .read(tasksApiProvider)
                                  .accept(o.taskId, o.date, o.date);
                              ref.invalidate(myTasksProvider);
                            } catch (e) {
                              if (context.mounted) showError(context, e);
                            }
                          },
                          child: Text(l10n.taskAccept),
                        )
                      : o.isHigh
                      ? Icon(
                          Icons.priority_high,
                          color: statusBad,
                          semanticLabel: l10n.taskHigh,
                        )
                      : null,
                  onTap: () => showTaskOccurrence(context, ref, o),
                  // Hold a task I accepted or finished to take it off my list.
                  onLongPress: o.accepted || o.done
                      ? () => _hide(context, ref, o)
                      : null,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One task of mine: the checklist, a note, a photo and the Done button.
Future<void> showTaskOccurrence(
  BuildContext context,
  WidgetRef ref,
  TaskOccurrence o,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: _OccurrenceSheet(occurrence: o),
  ),
);

class _OccurrenceSheet extends ConsumerStatefulWidget {
  const _OccurrenceSheet({required this.occurrence});

  final TaskOccurrence occurrence;

  @override
  ConsumerState<_OccurrenceSheet> createState() => _OccurrenceSheetState();
}

class _OccurrenceSheetState extends ConsumerState<_OccurrenceSheet> {
  late final _checked = {...widget.occurrence.checklistState};
  late final _note = TextEditingController(text: widget.occurrence.note);
  Uint8List? _photo;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (f == null) return;
    final bytes = await f.readAsBytes();
    if (mounted) setState(() => _photo = bytes);
  }

  Future<void> _done() async {
    setState(() => _busy = true);
    final api = ref.read(tasksApiProvider);
    try {
      String? path;
      if (_photo != null) {
        final me = ref.read(profileProvider).valueOrNull;
        if (me != null) {
          path = await api.uploadPhoto(
            widget.occurrence.groupId,
            me.id,
            _photo!,
          );
        }
      }
      await api.complete(
        widget.occurrence.id,
        checked: _checked.toList(),
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        photoPath: path,
      );
      ref.invalidate(myTasksProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final o = widget.occurrence;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(o.title, style: Theme.of(context).textTheme.titleLarge),
            Text('${o.groupName} · ${l10n.taskDueAt(o.dueLocal)}'),
            if (o.isOverdue)
              Text(
                l10n.taskOverdue,
                style: TextStyle(color: statusBad, fontWeight: FontWeight.w700),
              ),
            if (o.location != null) Text(o.location!),
            if (o.description != null) ...[
              const SizedBox(height: 8),
              Text(o.description!),
            ],
            if (o.checklist.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final c in o.checklist)
                CheckboxListTile(
                  key: Key('check-${c.text}'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(c.text),
                  value: _checked.contains(c.id),
                  onChanged: o.done
                      ? null
                      : (on) => setState(() {
                          if (on == true) {
                            _checked.add(c.id);
                          } else {
                            _checked.remove(c.id);
                          }
                        }),
                ),
            ],
            if (!o.done) ...[
              TextField(
                key: const Key('task-note'),
                controller: _note,
                maxLines: 2,
                maxLength: 1000,
                decoration: InputDecoration(labelText: l10n.taskNote),
              ),
              OutlinedButton.icon(
                key: const Key('task-photo'),
                onPressed: _pickPhoto,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(
                  _photo == null ? l10n.taskAddPhoto : l10n.requestPhotoAdded,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const Key('task-done'),
                onPressed: _busy ? null : _done,
                icon: const Icon(Icons.check),
                label: Text(l10n.taskMarkDone),
              ),
            ] else if (o.note != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(o.note!),
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> _hide(
  BuildContext context,
  WidgetRef ref,
  TaskOccurrence o,
) async {
  final l10n = AppLocalizations.of(context);
  final ok = await confirm(
    context,
    title: l10n.taskHideTitle(o.title),
    body: l10n.taskHideBody,
    confirmLabel: l10n.taskHide,
  );
  if (!ok) return;
  try {
    await ref.read(tasksApiProvider).hide(o.id);
    ref.invalidate(myTasksProvider);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
