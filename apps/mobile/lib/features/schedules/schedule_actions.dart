import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'board_controller.dart';
import '../insights/schedule_tools.dart';
import '../myduties/my_duties_api.dart';
import 'schedules_api.dart';
import 'schedules_models.dart';

/// Extra buttons of the board's app bar: auto-fill now, share in a later phase.
List<Widget> scheduleToolbar(
  BuildContext context,
  WidgetRef ref, {
  required ScheduleBoard board,
  required BoardState state,
}) {
  final l10n = AppLocalizations.of(context);
  return [
    if (state.editable && !board.isJoint)
      IconButton(
        key: const Key('auto-fill'),
        tooltip: l10n.autoFill,
        onPressed: state.busy
            ? null
            : () => runAutoFill(context, ref, board: board),
        icon: const Icon(Icons.auto_awesome),
      ),
    if (state.editable)
      IconButton(
        key: const Key('not-scheduled'),
        tooltip: l10n.notScheduledButton,
        onPressed: () => showUnscheduled(
          context,
          ref,
          board: board,
          controller: ref.read(
            boardControllerProvider((id: board.id, canEdit: true)).notifier,
          ),
        ),
        icon: const Icon(Icons.person_search_outlined),
      ),
    if (board.isShared)
      IconButton(
        key: const Key('revisions'),
        tooltip: l10n.revisionsHistory,
        onPressed: () =>
            GoRouter.of(context).push('/schedules/${board.id}/revisions'),
        icon: const Icon(Icons.history),
      ),
    IconButton(
      key: const Key('export-pdf'),
      tooltip: l10n.exportPdf,
      onPressed: () => exportSchedulePdf(context, board),
      icon: const Icon(Icons.picture_as_pdf_outlined),
    ),
    if (state.editable && !board.isJoint && board.isDraft)
      IconButton(
        key: const Key('share'),
        tooltip: l10n.shareSchedule,
        onPressed: state.busy ? null : () => shareSchedule(context, ref, board),
        icon: const Icon(Icons.ios_share),
      ),
  ];
}

/// Checks the draft, shows what is missing, and shares it with the group when confirmed.
Future<void> shareSchedule(
  BuildContext context,
  WidgetRef ref,
  ScheduleBoard board,
) async {
  final l10n = AppLocalizations.of(context);
  final api = ref.read(myDutiesApiProvider);
  try {
    final check = await api.preShareCheck(board.id);
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(l10n.shareTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.shareBody),
            const SizedBox(height: 12),
            // Each duty one by one: its title, its dates and how far it is filled.
            Text(
              l10n.shareDutiesTitle,
              style: Theme.of(ctx).textTheme.titleSmall,
            ),
            for (final d in board.duties)
              ListTile(
                key: Key('share-duty-${d.name}'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  d.filled == d.total
                      ? Icons.check_circle
                      : Icons.pending_outlined,
                  color: d.filled == d.total ? statusOk : statusWarn,
                ),
                title: Text(d.name),
                subtitle: Text(
                  '${_range(ctx, d.first, d.last)} · ${l10n.boardFilled(d.filled, d.total)}',
                ),
              ),
            const SizedBox(height: 8),
            Text(
              l10n.boardFilled(check.filled, check.total),
              key: const Key('share-filled'),
            ),
            if (!check.hasWarnings)
              Text(l10n.shareAllGood, key: const Key('share-good')),
            if (check.unfilled > 0) _warn(l10n.shareUnfilled(check.unfilled)),
            if (check.overAssigned > 0)
              _warn(l10n.shareOverAssigned(check.overAssigned)),
            if (check.withWarnings > 0)
              _warn(l10n.shareWithWarnings(check.withWarnings)),
            if (check.needsReplacement > 0)
              _warn(l10n.shareNeedsReplacement(check.needsReplacement)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('share-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.shareConfirm),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await api.shareSchedule(board.id);
    ref.invalidate(schedulesProvider(board.groupId));
    await ref
        .read(boardControllerProvider((id: board.id, canEdit: true)).notifier)
        .refresh();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.shareDone)));
    }
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// "Dec 1 – Dec 7" (or just "Dec 1").
String _range(BuildContext context, DateTime a, DateTime b) {
  final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
  return a == b ? fmt.format(a) : '${fmt.format(a)} – ${fmt.format(b)}';
}

Widget _warn(String text) => Padding(
  padding: const EdgeInsets.only(top: 6),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Icons.warning_amber_rounded, size: 18),
      const SizedBox(width: 6),
      Expanded(child: Text(text)),
    ],
  ),
);

/// Auto-fill: options sheet, the run, then a result sheet (filled, kept, unfilled with reasons).
Future<void> runAutoFill(
  BuildContext context,
  WidgetRef ref, {
  required ScheduleBoard board,
}) async {
  final l10n = AppLocalizations.of(context);
  final controller = ref.read(
    boardControllerProvider((id: board.id, canEdit: true)).notifier,
  );
  final options = await showModalBottomSheet<_AutoFillOptions>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _AutoFillSheet(board: board),
  );
  if (options == null || !context.mounted) return;
  try {
    final r = await controller.autoFill(
      onlyEmpty: options.onlyEmpty,
      dates: options.dates,
    );
    if (!context.mounted) return;
    final byId = {for (final s in board.slots) s.id: s};
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(l10n.autoFillDone),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.autoFillFilled(r.filled, r.considered),
                key: const Key('auto-fill-result'),
              ),
              if (r.kept > 0) Text(l10n.autoFillKept(r.kept)),
              if (r.unfilled.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.autoFillUnfilled(r.unfilled.length),
                  style: Theme.of(ctx).textTheme.titleSmall,
                ),
                for (final u in r.unfilled)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '• ${byId[u.slotId]?.postName ?? ''} · ${byId[u.slotId]?.shiftName ?? ''}'
                      ' — ${autoFillReason(l10n, u.reason)}',
                    ),
                  ),
              ],
              const SizedBox(height: 8),
              Text(l10n.autoFillUndoHint),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

String autoFillReason(AppLocalizations l10n, String code) => switch (code) {
  'NO_ELIGIBLE_MEMBERS' => l10n.reasonNoEligible,
  'ALL_UNAVAILABLE' => l10n.reasonAllUnavailable,
  'ALL_BUSY' => l10n.reasonAllBusy,
  _ => l10n.reasonLimits,
};

class _AutoFillOptions {
  const _AutoFillOptions(this.onlyEmpty, this.dates);

  final bool onlyEmpty;
  final List<DateTime> dates;
}

class _AutoFillSheet extends StatefulWidget {
  const _AutoFillSheet({required this.board});

  final ScheduleBoard board;

  @override
  State<_AutoFillSheet> createState() => _AutoFillSheetState();
}

class _AutoFillSheetState extends State<_AutoFillSheet> {
  bool _redo = false;
  final _days = <DateTime>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final days = <DateTime>[];
    for (
      var d = widget.board.startDate;
      !d.isAfter(widget.board.endDate);
      d = d.add(const Duration(days: 1))
    ) {
      days.add(d);
    }
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.autoFill, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(l10n.autoFillExplain),
            SwitchListTile(
              key: const Key('auto-redo'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.autoFillRedo),
              subtitle: Text(l10n.autoFillRedoHelp),
              value: _redo,
              onChanged: (v) => setState(() => _redo = v),
            ),
            Text(
              l10n.autoFillDays,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final d in days)
                  FilterChip(
                    key: Key('auto-day-${d.day}'),
                    label: Text(DateFormat('EEE d', locale).format(d)),
                    selected: _days.contains(d),
                    onSelected: (on) => setState(() {
                      if (on) {
                        _days.add(d);
                      } else {
                        _days.remove(d);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('auto-fill-run'),
              onPressed: () => Navigator.pop(
                context,
                _AutoFillOptions(!_redo, _days.toList()..sort()),
              ),
              icon: const Icon(Icons.auto_awesome),
              label: Text(l10n.autoFillRun),
            ),
          ],
        ),
      ),
    );
  }
}

/// Plain words for one problem the server found with an assignment.
String problemText(AppLocalizations l10n, Map<String, dynamic> p) {
  switch (p['code']) {
    case 'UNAVAILABLE':
      final until = (p['until'] as String?) ?? '';
      return switch (p['kind']) {
        'SICK' => l10n.problemSick(until),
        'BREAK' => l10n.problemBreak(until),
        _ => l10n.problemLeave(until),
      };
    case 'OVERLAP':
      final when = (p['when'] as String?) ?? '';
      return p['post_name'] != null
          ? l10n.problemOverlapHere(
              p['post_name'] as String,
              (p['shift_name'] as String?) ?? '',
              when,
            )
          : l10n.problemOverlapGroup((p['group_name'] as String?) ?? '', when);
    case 'NOT_ELIGIBLE':
      return l10n.problemNotEligible;
    case 'REST':
      return l10n.problemRest(
        (p['hours'] as num?)?.toInt() ?? 0,
        (p['when'] as String?) ?? '',
      );
    case 'MAX_PER_DAY':
      return l10n.problemMaxDay(
        (p['count'] as num?)?.toInt() ?? 0,
        (p['max'] as num?)?.toInt() ?? 0,
      );
    case 'MAX_PER_WEEK':
      return l10n.problemMaxWeek(
        (p['count'] as num?)?.toInt() ?? 0,
        (p['max'] as num?)?.toInt() ?? 0,
      );
    default:
      return '${p['code']}';
  }
}

/// Sends edits; when the server says they need a reason (over-assigning, sick, not eligible,
/// rest rules) shows what is wrong and sends them again with the scheduler's reason.
/// Returns true when the edits were applied.
Future<bool> runWithConfirmation(
  BuildContext context,
  BoardController controller,
  List<Map<String, dynamic>> ops,
) async {
  final first = await controller.run(ops);
  if (first.applied) return true;
  if (!context.mounted) return false;
  final reason = await _askReason(context, first.problems);
  if (reason == null || !context.mounted) return false;
  final second = await controller.run(ops, reason: reason);
  return second.applied;
}

Future<String?> _askReason(
  BuildContext context,
  List<Map<String, dynamic>> problems,
) {
  final l10n = AppLocalizations.of(context);
  final text = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        scrollable: true,
        title: Text(l10n.warnTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final p in problems)
                for (final one
                    in ((p['problems'] as List?) ?? const [])
                        .cast<Map<String, dynamic>>())
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 18),
                        const SizedBox(width: 6),
                        Expanded(child: Text(problemText(l10n, one))),
                      ],
                    ),
                  ),
              const SizedBox(height: 8),
              Text(l10n.warnReasonHelp),
              TextField(
                key: const Key('override-reason'),
                controller: text,
                maxLength: 200,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: l10n.warnReason),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.warnObey),
          ),
          FilledButton(
            key: const Key('override-confirm'),
            onPressed: () => Navigator.pop(
              ctx,
              text.text.trim().isEmpty
                  ? l10n.warnDefaultReason
                  : text.text.trim(),
            ),
            child: Text(l10n.warnIgnore),
          ),
        ],
      ),
    ),
  );
}

Future<void> deleteDraft(
  BuildContext context,
  WidgetRef ref,
  ScheduleBoard board,
) async {
  final l10n = AppLocalizations.of(context);
  final ok = await confirm(
    context,
    title: l10n.scheduleDeleteTitle(board.name),
    body: l10n.scheduleDeleteBody,
    confirmLabel: l10n.delete,
    destructive: true,
  );
  if (!ok || !context.mounted) return;
  try {
    await ref.read(schedulesApiProvider).deleteSchedule(board.id);
    ref.invalidate(schedulesProvider(board.groupId));
    if (context.mounted) Navigator.of(context).pop();
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

Future<void> archiveSchedule(
  BuildContext context,
  WidgetRef ref,
  ScheduleBoard board,
) async {
  final l10n = AppLocalizations.of(context);
  final ok = await confirm(
    context,
    title: l10n.scheduleArchiveTitle(board.name),
    body: l10n.scheduleArchiveBody,
    confirmLabel: l10n.scheduleArchive,
  );
  if (!ok || !context.mounted) return;
  try {
    await ref.read(schedulesApiProvider).archiveSchedule(board.id);
    ref.invalidate(schedulesProvider(board.groupId));
    if (context.mounted) Navigator.of(context).pop();
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
