import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../app/theme.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/permissions.dart';
import '../myduties/my_duties_models.dart';
import '../profile/profile.dart';
import 'insights_api.dart';

String swapStatusLabel(AppLocalizations l10n, String status) =>
    switch (status) {
      'PENDING_TARGET' => l10n.swapWaitingColleague,
      'PENDING_SCHEDULER' => l10n.swapWaitingScheduler,
      'APPROVED' => l10n.requestApproved,
      'REJECTED' => l10n.requestRejected,
      _ => l10n.requestCancelled,
    };

/// Swap requests: mine (as the one asking or asked) and, for schedulers, the inbox.
class SwapsScreen extends ConsumerWidget {
  const SwapsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    final scheduler =
        (perms?.can(GroupPermission.schedule) ?? false) ||
        (perms?.can(GroupPermission.jointSchedule) ?? false);
    return DefaultTabController(
      length: scheduler ? 2 : 1,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.tileSwaps),
          bottom: scheduler
              ? TabBar(
                  tabs: [
                    Tab(text: l10n.swapsMine),
                    Tab(text: l10n.swapsInbox),
                  ],
                )
              : null,
        ),
        body: scheduler
            ? TabBarView(
                children: [
                  _SwapList(groupId: groupId, inbox: false),
                  _SwapList(groupId: groupId, inbox: true),
                ],
              )
            : _SwapList(groupId: groupId, inbox: false),
      ),
    );
  }
}

class _SwapList extends ConsumerWidget {
  const _SwapList({required this.groupId, required this.inbox});

  final String groupId;
  final bool inbox;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(swapsProvider((groupId: groupId, inbox: inbox)));
    final me = ref.watch(profileProvider).valueOrNull?.id;
    final locale = Localizations.localeOf(context).toString();
    final fmt = DateFormat.MMMEd(locale);
    final api = ref.read(insightsApiProvider);

    Future<void> act(Future<void> Function() action) async {
      try {
        await action();
        ref.invalidate(swapsProvider((groupId: groupId, inbox: true)));
        ref.invalidate(swapsProvider((groupId: groupId, inbox: false)));
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

    return list.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
      data: (all) {
        if (all.isEmpty) return Center(child: Text(l10n.swapsNone));
        return RefreshIndicator(
          onRefresh: () async => ref.refresh(
            swapsProvider((groupId: groupId, inbox: inbox)).future,
          ),
          child: ListView(
            children: [
              for (final s in all)
                Card(
                  key: Key('swap-${s.id}'),
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.exchange
                              ? l10n.swapExchangeLine(
                                  s.requesterName,
                                  s.targetName,
                                )
                              : l10n.swapGiveLine(
                                  s.requesterName,
                                  s.targetName,
                                ),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          '${s.givePost} · ${s.giveShift} · ${fmt.format(s.giveDate)} ${s.giveStart}–${s.giveEnd}',
                        ),
                        if (s.exchange)
                          Text(
                            '⇄ ${s.takePost} · ${s.takeShift} · ${fmt.format(s.takeDate!)} ${s.takeStart}–${s.takeEnd}',
                          ),
                        if (s.note != null)
                          Text(
                            s.note!,
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            swapStatusLabel(l10n, s.status),
                            if (s.decisionComment != null) s.decisionComment!,
                          ].join(' · '),
                          key: Key('swap-status-${s.id}'),
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (s.status == 'PENDING_TARGET' &&
                                s.targetId == me) ...[
                              FilledButton(
                                style: compactButton,
                                key: Key('accept-swap-${s.id}'),
                                onPressed: () =>
                                    act(() => api.respondSwap(s.id, true)),
                                child: Text(l10n.swapAccept),
                              ),
                              OutlinedButton(
                                style: compactButton,
                                key: Key('decline-swap-${s.id}'),
                                onPressed: () =>
                                    act(() => api.respondSwap(s.id, false)),
                                child: Text(l10n.swapDecline),
                              ),
                            ],
                            if (s.open && s.requesterId == me)
                              TextButton(
                                key: Key('cancel-swap-${s.id}'),
                                onPressed: () =>
                                    act(() => api.cancelSwap(s.id)),
                                child: Text(l10n.cancel),
                              ),
                            if (inbox && s.status == 'PENDING_SCHEDULER') ...[
                              FilledButton(
                                key: Key('approve-swap-${s.id}'),
                                onPressed: () =>
                                    act(() => api.decideSwap(s.id, true)),
                                child: Text(l10n.inboxApprove),
                              ),
                              OutlinedButton(
                                key: Key('reject-swap-${s.id}'),
                                onPressed: () =>
                                    act(() => api.decideSwap(s.id, false)),
                                child: Text(l10n.inboxReject),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// "Request swap" for one of my duties: choose a colleague, optionally exchange duties.
Future<void> showRequestSwap(
  BuildContext context,
  WidgetRef ref,
  MyDuty duty,
) async {
  final l10n = AppLocalizations.of(context);
  final api = ref.read(insightsApiProvider);
  List<SwapCandidate> candidates;
  try {
    candidates = await api.swapCandidates(duty.assignmentId);
  } catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (!context.mounted) return;
  final note = TextEditingController();
  final picked = await showModalBottomSheet<(SwapCandidate, SwapDuty?)>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      builder: (ctx, scroll) => Column(
        children: [
          ListTile(
            title: Text(
              l10n.swapRequestTitle,
              style: Theme.of(ctx).textTheme.titleMedium,
            ),
            subtitle: Text(
              '${duty.postName} · ${duty.shiftName} · ${duty.startLocal}–${duty.endLocal}',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const Key('swap-note'),
              controller: note,
              maxLength: 300,
              decoration: InputDecoration(labelText: l10n.swapNote),
            ),
          ),
          Expanded(
            child: ListView(
              controller: scroll,
              children: [
                for (final c in candidates)
                  ExpansionTile(
                    key: Key('swap-with-${c.displayName}'),
                    title: Text(c.displayName),
                    subtitle: c.rankTitle == null ? null : Text(c.rankTitle!),
                    children: [
                      ListTile(
                        key: Key('take-over-${c.displayName}'),
                        dense: true,
                        leading: const Icon(Icons.arrow_forward),
                        title: Text(l10n.swapTakeOver),
                        onTap: () => Navigator.pop(ctx, (c, null)),
                      ),
                      for (final d in c.duties)
                        ListTile(
                          key: Key(
                            'exchange-${c.displayName}-${d.assignmentId}',
                          ),
                          dense: true,
                          leading: const Icon(Icons.swap_horiz),
                          title: Text(
                            l10n.swapExchangeWith('${d.post} · ${d.shift}'),
                          ),
                          subtitle: Text(
                            '${DateFormat.MMMEd(Localizations.localeOf(ctx).toString()).format(d.date)} ${d.start}–${d.end}',
                          ),
                          onTap: () => Navigator.pop(ctx, (c, d)),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  if (picked == null || !context.mounted) return;
  try {
    await api.requestSwap(
      duty.assignmentId,
      picked.$1.userId,
      targetAssignment: picked.$2?.assignmentId,
      note: note.text.trim().isEmpty ? null : note.text.trim(),
    );
    ref.invalidate(swapsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.swapSent)));
    }
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
