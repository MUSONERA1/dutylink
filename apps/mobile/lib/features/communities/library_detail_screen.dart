import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'library_api.dart';
import 'library_screens.dart';

Color _hex(String h) => Color(int.parse('FF${h.substring(1)}', radix: 16));

/// Asks which other groups should get [item] and gives it to them.
Future<void> giveLibraryItemToMore(
  BuildContext context,
  WidgetRef ref,
  String communityId,
  LibraryItem item,
) async {
  final l10n = AppLocalizations.of(context);
  final chosen = <String>{};
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        scrollable: true,
        title: Text(l10n.libraryGiveTitle(item.title)),
        content: SingleChildScrollView(
          child: GroupChooser(
            communityId: communityId,
            chosen: chosen,
            disabled: {for (final g in item.groups) g.id},
            onChanged: (v) => setState(() {
              chosen
                ..clear()
                ..addAll(v);
            }),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('give-confirm'),
            onPressed: chosen.isEmpty ? null : () => Navigator.pop(ctx, true),
            child: Text(l10n.librarySend),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    await ref.read(libraryApiProvider).publish(item.id, chosen.toList());
    ref.invalidate(libraryItemsProvider(communityId));
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// One duty of the community, read-only and in three clear parts: what it is, its posts with
/// their shifts, and the groups that have it. Changing the duty itself is the Edit button; giving
/// it to more groups or taking it back from one happens here, one tap each.
class LibraryDutyDetailScreen extends ConsumerWidget {
  const LibraryDutyDetailScreen({
    super.key,
    required this.communityId,
    required this.itemId,
  });

  final String communityId;
  final String itemId;

  Future<void> _takeBack(
    BuildContext context,
    WidgetRef ref,
    LibraryItem item,
    ({String id, String name}) g,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.libraryRemoveTitle(g.name),
      body: l10n.libraryRemoveBody,
      confirmLabel: l10n.libraryRemove,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(libraryApiProvider).removeDutyGroup(item.id, g.id);
      ref.invalidate(libraryItemsProvider(communityId));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final items = ref.watch(libraryItemsProvider(communityId));
    return items.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(groupErrorMessage(l10n, e))),
      ),
      data: (all) {
        final item = all.where((i) => i.id == itemId).firstOrNull;
        if (item == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.errorNotFound)),
          );
        }
        final text = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(
            title: Text(item.title),
            actions: [
              TextButton.icon(
                key: const Key('duty-edit'),
                onPressed: () async {
                  await context.push(
                    '/communities/$communityId/library/edit',
                    extra: item,
                  );
                  ref.invalidate(libraryItemsProvider(communityId));
                },
                icon: const Icon(Icons.edit_outlined, color: white),
                label: Text(
                  l10n.libraryEditButton,
                  style: const TextStyle(color: white),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Row(
                children: [
                  CircleAvatar(radius: 12, backgroundColor: _hex(item.color)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${l10n.libraryPosts(item.postCount)} · '
                      '${l10n.libraryGroupCount(item.groups.length)}',
                      style: text.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(l10n.libraryPostsHeading, style: text.titleMedium),
              for (final p in item.posts)
                Card(
                  key: ValueKey('post-${p.name}'),
                  margin: const EdgeInsets.only(top: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.place_outlined, color: navy),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(p.name, style: text.titleSmall),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        for (final s in p.shifts)
                          Padding(
                            padding: const EdgeInsets.only(left: 32, top: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${s.name} · ${s.start}–${s.end}',
                                  ),
                                ),
                                Text(l10n.shiftPeople(s.manpower)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              Text(l10n.libraryGroupsWithDuty, style: text.titleMedium),
              if (item.groups.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(l10n.libraryNoGroups),
                ),
              for (final g in item.groups)
                ListTile(
                  key: ValueKey('given-${g.name}'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.groups_outlined),
                  title: Text(g.name),
                  trailing: IconButton(
                    key: Key('remove-group-${g.name}'),
                    tooltip: l10n.libraryRemove,
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => _takeBack(context, ref, item, g),
                  ),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('give-more'),
                onPressed: () =>
                    giveLibraryItemToMore(context, ref, communityId, item),
                icon: const Icon(Icons.send_outlined),
                label: Text(l10n.libraryGiveOthers),
              ),
            ],
          ),
        );
      },
    );
  }
}
