import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'board_controller.dart';
import 'schedules_api.dart';
import 'schedules_models.dart';

/// Extra buttons of the board's app bar (auto-fill, share) are added here by later phases.
List<Widget> scheduleToolbar(
  BuildContext context,
  WidgetRef ref, {
  required ScheduleBoard board,
  required BoardState state,
}) => const [];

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
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('override-confirm'),
            onPressed: text.text.trim().isEmpty
                ? null
                : () => Navigator.pop(ctx, text.text.trim()),
            child: Text(l10n.warnAssignAnyway),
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
