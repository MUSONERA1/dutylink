import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../chat/chat_api.dart';
import '../communities/library_screens.dart';
import '../groups/groups_api.dart';
import 'board_controller.dart';
import 'schedules_api.dart';
import 'schedules_models.dart';

/// Everything about a schedule shared with other groups of the community: who joined, who is
/// ready, the code (for the host), and the steps Ready, Finalize and Share to my group.
class JointPanel extends ConsumerWidget {
  const JointPanel({super.key, required this.board, required this.state});

  final ScheduleBoard board;
  final BoardState state;

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action, {
    String? done,
  }) async {
    try {
      await action();
      ref.invalidate(schedulesProvider(board.groupId));
      await ref
          .read(boardControllerProvider((id: board.id, canEdit: true)).notifier)
          .refresh();
      if (done != null && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(done)));
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  /// The host picks groups of its community as stakeholders: they see this schedule, fill their
  /// own places and share it with their own members.
  Future<void> _chooseStakeholders(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final joint = board.joint;
    if (joint == null) return;
    final community = ref
        .read(myGroupsProvider)
        .valueOrNull
        ?.where((g) => g.id == joint.hostGroupId)
        .firstOrNull
        ?.communityId;
    if (community == null) return;
    final chosen = <String>{};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(l10n.jointChooseStakeholders),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.jointStakeholdersHelp),
                GroupChooser(
                  communityId: community,
                  chosen: chosen,
                  disabled: {for (final p in joint.participants) p.groupId},
                  onChanged: (v) => setState(() {
                    chosen
                      ..clear()
                      ..addAll(v);
                  }),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('stakeholders-confirm'),
              onPressed: chosen.isEmpty ? null : () => Navigator.pop(ctx, true),
              child: Text(l10n.jointAddStakeholders),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await _run(
      context,
      ref,
      () => ref
          .read(schedulesApiProvider)
          .addStakeholders(board.id, chosen.toList()),
      done: l10n.jointStakeholdersAdded,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final joint = board.joint;
    if (joint == null) return const SizedBox.shrink();
    final api = ref.read(schedulesApiProvider);
    final controller = ref.read(
      boardControllerProvider((id: board.id, canEdit: true)).notifier,
    );
    final mine = joint.myGroups;
    final iAmHost = mine.any((g) => g.id == joint.hostGroupId);
    final active = state.pickerGroupId;
    JointParticipant? part(String id) =>
        joint.participants.where((p) => p.groupId == id).firstOrNull;
    final locale = Localizations.localeOf(context).toString();

    return Container(
      key: const Key('joint-panel'),
      width: double.infinity,
      color: surfaceSoft,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.handshake_outlined, color: navy, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.jointHostedBy(joint.hostGroupName),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Text(
                joint.collecting
                    ? l10n.jointStageCollecting
                    : l10n.jointStageFinal,
                key: const Key('joint-stage'),
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 0,
            children: [
              for (final p in joint.participants)
                Chip(
                  key: Key('participant-${p.name}'),
                  visualDensity: VisualDensity.compact,
                  avatar: Icon(
                    p.status == 'PENDING'
                        ? Icons.hourglass_empty
                        : p.shared
                        ? Icons.send
                        : p.ready
                        ? Icons.check_circle
                        : Icons.edit_outlined,
                    size: 16,
                    color: p.ready || p.shared ? statusOk : textDark,
                  ),
                  label: Text(
                    '${p.name} · ${l10n.jointFilled(p.filled)}'
                    '${p.status == 'PENDING' ? ' · ${l10n.jointWaiting}' : ''}',
                  ),
                ),
            ],
          ),
          if (mine.length > 1 && joint.collecting)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Text(l10n.jointSchedulingFor),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    key: const Key('joint-group-picker'),
                    value: active,
                    items: [
                      for (final g in mine)
                        DropdownMenuItem(value: g.id, child: Text(g.name)),
                    ],
                    onChanged: (v) =>
                        v == null ? null : controller.selectGroup(v),
                  ),
                ],
              ),
            ),
          if (iAmHost && joint.collecting)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('choose-stakeholders'),
                icon: const Icon(Icons.group_add_outlined),
                label: Text(l10n.jointChooseStakeholders),
                onPressed: () => _chooseStakeholders(context, ref),
              ),
            ),
          if (iAmHost && joint.code != null && joint.collecting) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  l10n.jointCode,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(width: 8),
                SelectableText(
                  joint.code!,
                  key: const Key('joint-code'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: navy,
                  ),
                ),
                IconButton(
                  key: const Key('copy-code'),
                  tooltip: l10n.jointCopy,
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: joint.code!));
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(l10n.jointCopied)));
                    }
                  },
                ),
                IconButton(
                  key: const Key('regenerate-code'),
                  tooltip: l10n.jointRegenerate,
                  icon: const Icon(Icons.refresh, size: 18),
                  onPressed: () => _run(
                    context,
                    ref,
                    () => api.regenerateJointCode(board.id),
                    done: l10n.jointRegenerated,
                  ),
                ),
              ],
            ),
            if (joint.codeExpiresAt != null)
              Text(
                l10n.jointExpires(
                  DateFormat.yMMMd(
                    locale,
                  ).format(joint.codeExpiresAt!.toLocal()),
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            SwitchListTile(
              key: const Key('require-approval'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.jointRequireApproval),
              value: joint.requireApproval,
              onChanged: (v) => _run(
                context,
                ref,
                () => api.setJointOptions(
                  board.id,
                  expiresAt: joint.codeExpiresAt,
                  requireApproval: v,
                ),
              ),
            ),
          ],
          // Groups waiting for the host's answer.
          if (iAmHost && joint.collecting)
            for (final p in joint.participants.where(
              (p) => p.status == 'PENDING',
            ))
              Row(
                key: Key('pending-${p.name}'),
                children: [
                  Expanded(child: Text(l10n.jointWantsToJoin(p.name))),
                  TextButton(
                    onPressed: () => _run(
                      context,
                      ref,
                      () => api.decideJoin(board.id, p.groupId, false),
                    ),
                    child: Text(l10n.jointDecline),
                  ),
                  FilledButton(
                    key: Key('accept-${p.name}'),
                    onPressed: () => _run(
                      context,
                      ref,
                      () => api.decideJoin(board.id, p.groupId, true),
                    ),
                    child: Text(l10n.jointAccept),
                  ),
                ],
              ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (mine.isNotEmpty)
                OutlinedButton.icon(
                  key: const Key('joint-chat'),
                  onPressed: () async {
                    try {
                      final id = await ref
                          .read(chatApiProvider)
                          .jointConversation(board.id);
                      if (context.mounted) context.push('/chat/$id');
                    } catch (e) {
                      if (context.mounted) showError(context, e);
                    }
                  },
                  icon: const Icon(Icons.forum_outlined, size: 18),
                  label: Text(l10n.chatJointChat),
                ),
              if (joint.collecting)
                for (final g in mine)
                  if (part(g.id) != null)
                    OutlinedButton.icon(
                      key: Key('ready-${g.name}'),
                      onPressed: () => _run(
                        context,
                        ref,
                        () => api.setGroupReady(
                          board.id,
                          g.id,
                          !part(g.id)!.ready,
                        ),
                      ),
                      icon: Icon(
                        part(g.id)!.ready ? Icons.undo : Icons.check,
                        size: 18,
                      ),
                      label: Text(
                        part(g.id)!.ready
                            ? l10n.jointNotReady(g.name)
                            : l10n.jointMarkReady(g.name),
                      ),
                    ),
              if (joint.collecting && iAmHost)
                FilledButton.icon(
                  key: const Key('finalize'),
                  onPressed: () async {
                    final ok = await confirm(
                      context,
                      title: l10n.jointFinalizeTitle,
                      body: l10n.jointFinalizeBody,
                      confirmLabel: l10n.jointFinalize,
                    );
                    if (!ok || !context.mounted) return;
                    await _run(
                      context,
                      ref,
                      () => api.finalizeJoint(board.id),
                      done: l10n.jointFinalized,
                    );
                  },
                  icon: const Icon(Icons.lock_outline, size: 18),
                  label: Text(l10n.jointFinalize),
                ),
              if (!joint.collecting)
                for (final g in mine)
                  if (part(g.id) != null && !part(g.id)!.shared)
                    FilledButton.icon(
                      key: Key('share-${g.name}'),
                      onPressed: () => _run(
                        context,
                        ref,
                        () => api.shareJoint(board.id, g.id),
                        done: l10n.shareDone,
                      ),
                      icon: const Icon(Icons.ios_share, size: 18),
                      label: Text(l10n.jointShareTo(g.name)),
                    ),
              if (!joint.collecting &&
                  iAmHost &&
                  !joint.participants.any((p) => p.shared))
                OutlinedButton.icon(
                  key: const Key('reopen'),
                  onPressed: () =>
                      _run(context, ref, () => api.reopenJoint(board.id)),
                  icon: const Icon(Icons.lock_open, size: 18),
                  label: Text(l10n.jointReopen),
                ),
              if (joint.collecting)
                for (final g in mine)
                  if (g.id != joint.hostGroupId && part(g.id) != null)
                    TextButton(
                      key: Key('leave-${g.name}'),
                      onPressed: () async {
                        final ok = await confirm(
                          context,
                          title: l10n.jointLeaveTitle(g.name),
                          body: l10n.jointLeaveBody,
                          confirmLabel: l10n.jointLeave,
                          destructive: true,
                        );
                        if (!ok || !context.mounted) return;
                        try {
                          await api.leaveJoint(board.id, g.id);
                          ref.invalidate(schedulesProvider(board.groupId));
                          if (context.mounted) Navigator.of(context).maybePop();
                        } catch (e) {
                          if (context.mounted) showError(context, e);
                        }
                      },
                      child: Text(l10n.jointLeave),
                    ),
            ],
          ),
        ],
      ),
    );
  }
}
