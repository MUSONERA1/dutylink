import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/permissions.dart';
import 'duties_api.dart';
import 'duties_models.dart';
import 'duties_screen.dart';

/// One duty with its posts and their shifts.
class DutyDetailScreen extends ConsumerWidget {
  const DutyDetailScreen({
    super.key,
    required this.groupId,
    required this.dutyId,
  });

  final String groupId;
  final String dutyId;

  Future<void> _deleteDuty(
    BuildContext context,
    WidgetRef ref,
    DutyView duty,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.dutyDeleteTitle(duty.name),
      body: l10n.dutyDeleteBody,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(dutiesApiProvider).deleteDuty(duty.id);
      ref.invalidate(dutyTreeProvider(groupId));
      if (context.mounted) context.pop();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _deletePost(
    BuildContext context,
    WidgetRef ref,
    PostView post,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.postDeleteTitle(post.name),
      body: l10n.postDeleteBody,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(dutiesApiProvider).deletePost(post.id);
      ref.invalidate(dutyTreeProvider(groupId));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  /// The number of people on a shift: the one thing a group admin may change on a community duty
  /// besides switching posts on and off.
  Future<void> _editPeople(
    BuildContext context,
    WidgetRef ref,
    ShiftView shift,
  ) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: '${shift.manpower}');
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(l10n.shiftPeopleEdit(shift.name)),
        content: TextField(
          key: const Key('people-field'),
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.shiftManpower),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('people-save'),
            onPressed: () {
              final n = int.tryParse(controller.text.trim());
              if (n != null && n >= 1 && n <= 500) Navigator.pop(ctx, n);
            },
            child: Text(l10n.settingsSave),
          ),
        ],
      ),
    );
    if (value == null || !context.mounted) return;
    try {
      await ref.read(dutiesApiProvider).setShiftManpower(shift.id, value);
      ref.invalidate(dutyTreeProvider(groupId));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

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

    return tree.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(groupErrorMessage(l10n, e))),
      ),
      data: (duties) {
        final duty = duties.where((d) => d.id == dutyId).firstOrNull;
        if (duty == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.errorNotFound)),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(duty.name),
            actions: [
              if (canEdit && !duty.fromCommunity)
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'edit') {
                      showDutyDialog(
                        context,
                        ref,
                        groupId: groupId,
                        existing: duty,
                      );
                    } else {
                      _deleteDuty(context, ref, duty);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'edit', child: Text(l10n.dutyEdit)),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(l10n.dutyDelete),
                    ),
                  ],
                ),
            ],
          ),
          floatingActionButton: canEdit && !duty.fromCommunity
              ? FloatingActionButton.extended(
                  heroTag: null,
                  key: const Key('add-post'),
                  onPressed: () =>
                      context.push('/groups/$groupId/duties/$dutyId/posts/new'),
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: Text(l10n.postNew),
                )
              : null,
          body: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(dutyTreeProvider(groupId));
              await ref.read(dutyTreeProvider(groupId).future);
            },
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                if (duty.fromCommunity)
                  Card(
                    key: const Key('community-duty-note'),
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: ListTile(
                      leading: const Icon(Icons.account_balance_outlined),
                      title: Text(l10n.dutyFromCommunity),
                      subtitle: Text(l10n.dutyFromCommunityHelp),
                    ),
                  ),
                if (duty.description != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Text(duty.description!),
                  ),
                if (duty.posts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      canEdit ? l10n.postsEmptyAdmin : l10n.postsEmpty,
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final p in duty.posts)
                  Card(
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.place_outlined,
                                color: colorFromHex(duty.color),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  p.name,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                              ),
                              if (canEdit)
                                Switch(
                                  key: Key('post-enabled-${p.name}'),
                                  value: p.enabled,
                                  onChanged: (on) async {
                                    try {
                                      await ref
                                          .read(dutiesApiProvider)
                                          .setPostEnabled(p.id, on);
                                      ref.invalidate(dutyTreeProvider(groupId));
                                    } catch (e) {
                                      if (context.mounted) {
                                        showError(context, e);
                                      }
                                    }
                                  },
                                )
                              else if (!p.enabled)
                                Text(
                                  l10n.dutyDisabled,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              if (canEdit && !duty.fromCommunity) ...[
                                IconButton(
                                  key: Key('edit-post-${p.name}'),
                                  tooltip: l10n.postEdit,
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => context.push(
                                    '/groups/$groupId/duties/$dutyId/posts/${p.id}',
                                  ),
                                ),
                                IconButton(
                                  tooltip: l10n.delete,
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _deletePost(context, ref, p),
                                ),
                              ],
                            ],
                          ),
                          if (p.location != null) Text(p.location!),
                          const SizedBox(height: 8),
                          if (p.shifts.isEmpty)
                            Text(l10n.shiftsNone)
                          else
                            for (final s in p.shifts)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.schedule, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${s.name} · ${shiftTimes(l10n, s)}',
                                      ),
                                    ),
                                    Text(l10n.shiftPeople(s.manpower)),
                                    if (canEdit && duty.fromCommunity)
                                      IconButton(
                                        key: Key(
                                          'edit-people-${p.name}-${s.name}',
                                        ),
                                        tooltip: l10n.shiftPeopleEdit(s.name),
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                        ),
                                        onPressed: () =>
                                            _editPeople(context, ref, s),
                                      ),
                                  ],
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
