import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import 'announcements_api.dart';
import 'communities_api.dart';
import 'community_nav.dart';
import 'library_screens.dart';

String _when(BuildContext context, DateTime t) => DateFormat.MMMd(
  Localizations.localeOf(context).toString(),
).add_Hm().format(t.toLocal());

/// Title and message of an announcement on a page of its own (a dialog is too small for the
/// keyboard, the message and the groups). Returns null when the person backs out.
Future<({String title, String body})?> _compose(
  BuildContext context, {
  required String heading,
  String? help,
  Widget Function(VoidCallback refresh)? extra,
  bool Function()? canSend,
}) => Navigator.of(context).push<({String title, String body})>(
  MaterialPageRoute(
    builder: (_) => _ComposePage(
      heading: heading,
      help: help,
      extra: extra,
      canSend: canSend,
    ),
  ),
);

class _ComposePage extends StatefulWidget {
  const _ComposePage({
    required this.heading,
    this.help,
    this.extra,
    this.canSend,
  });

  final String heading;
  final String? help;
  final Widget Function(VoidCallback refresh)? extra;
  final bool Function()? canSend;

  @override
  State<_ComposePage> createState() => _ComposePageState();
}

class _ComposePageState extends State<_ComposePage> {
  final _title = TextEditingController();
  final _body = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  bool get _ready =>
      _title.text.trim().isNotEmpty &&
      _body.text.trim().isNotEmpty &&
      (widget.canSend?.call() ?? true);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.heading)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (widget.help != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(widget.help!),
                    ),
                  TextField(
                    key: const Key('announce-title'),
                    controller: _title,
                    maxLength: 80,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(labelText: l10n.announceTitle),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    key: const Key('announce-body'),
                    controller: _body,
                    minLines: 4,
                    maxLines: 10,
                    maxLength: 2000,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: l10n.announceBody,
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (widget.extra != null)
                    widget.extra!(() => setState(() {})),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('announce-send'),
                  onPressed: _ready
                      ? () => Navigator.pop(context, (
                          title: _title.text.trim(),
                          body: _body.text.trim(),
                        ))
                      : null,
                  icon: const Icon(Icons.send_outlined),
                  label: Text(l10n.announceSend),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    super.key,
    required this.title,
    required this.body,
    required this.meta,
    this.children = const [],
    this.onDelete,
  });

  final String title;
  final String body;
  final String meta;
  final List<Widget> children;

  /// Given to those who may delete it (the admins).
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.campaign_outlined, color: navy),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (onDelete != null)
                IconButton(
                  key: const Key('announcement-delete'),
                  tooltip: AppLocalizations.of(context).delete,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.delete_outline, color: statusBad),
                  onPressed: onDelete,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(meta, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 8),
          Text(body),
          ...children,
        ],
      ),
    ),
  );
}

/// The announcements of a community. The super admin sends to the admins of the groups they
/// choose; a group admin sees what reached their group and passes it on to their members.
class CommunityAnnouncementsScreen extends ConsumerWidget {
  const CommunityAnnouncementsScreen({super.key, required this.communityId});

  final String communityId;

  Future<void> _new(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final chosen = <String>{};
    final result = await _compose(
      context,
      heading: l10n.announceNewCommunity,
      help: l10n.announceNewCommunityHelp,
      canSend: () => chosen.isNotEmpty,
      extra: (refresh) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            l10n.announceToAdmins,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          GroupChooser(
            communityId: communityId,
            chosen: chosen,
            onChanged: (v) {
              chosen
                ..clear()
                ..addAll(v);
              refresh();
            },
          ),
        ],
      ),
    );
    if (result == null || !context.mounted) return;
    try {
      await ref
          .read(announcementsApiProvider)
          .send(
            communityId,
            title: result.title,
            body: result.body,
            groupIds: chosen.toList(),
          );
      ref.invalidate(communityAnnouncementsProvider(communityId));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.announceSentToAdmins(chosen.length))),
        );
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _forward(
    BuildContext context,
    WidgetRef ref,
    CommunityAnnouncement a,
    AnnouncementTarget g,
  ) async {
    final l10n = AppLocalizations.of(context);
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(l10n.announceForwardTitle(g.name)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(a.title, style: Theme.of(ctx).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(a.body, maxLines: 4, overflow: TextOverflow.ellipsis),
            TextField(
              key: const Key('forward-note'),
              controller: note,
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.announceNote),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('forward-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.announceForward),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref
          .read(announcementsApiProvider)
          .forward(
            a.id,
            g.id,
            note: note.text.trim().isEmpty ? null : note.text.trim(),
          );
      ref.invalidate(communityAnnouncementsProvider(communityId));
      ref.invalidate(groupAnnouncementsProvider(g.id));
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.announceForwarded)));
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(communityAnnouncementsProvider(communityId));
    final admin =
        ref.watch(communityProvider(communityId)).valueOrNull?.isAdmin ?? false;
    return CommunityScaffold(
      communityId: communityId,
      current: CommunityTab.announcements,
      title: l10n.communityTabAnnouncements,
      floatingActionButton: admin
          ? FloatingActionButton.extended(
              heroTag: null,
              key: const Key('announce-new'),
              icon: const Icon(Icons.campaign_outlined),
              label: Text(l10n.announceNew),
              onPressed: () => _new(context, ref),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(communityAnnouncementsProvider(communityId));
          await ref.read(communityAnnouncementsProvider(communityId).future);
        },
        child: list.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(groupErrorMessage(l10n, e))),
              ),
            ],
          ),
          data: (items) => items.isEmpty
              ? ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        admin
                            ? l10n.announceEmptyAdmin
                            : l10n.announceEmptyMember,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    for (final a in items)
                      _AnnouncementCard(
                        key: ValueKey('announcement-${a.id}'),
                        onDelete: admin
                            ? () => _deleteAnnouncement(context, ref, a.id, () {
                                ref.invalidate(
                                  communityAnnouncementsProvider(communityId),
                                );
                              })
                            : null,
                        title: a.title,
                        body: a.body,
                        meta: [
                          ?a.authorName,
                          _when(context, a.createdAt),
                        ].join(' · '),
                        children: [
                          const SizedBox(height: 8),
                          for (final g in a.groups)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    g.name,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall,
                                  ),
                                  if (g.forwarded)
                                    Chip(
                                      key: Key('forwarded-${g.name}'),
                                      avatar: const Icon(Icons.check, size: 16),
                                      label: Text(l10n.announceForwardedBadge),
                                      visualDensity: VisualDensity.compact,
                                    )
                                  else if (!a.mine)
                                    FilledButton.tonalIcon(
                                      key: Key('forward-${g.name}'),
                                      icon: const Icon(Icons.forward, size: 18),
                                      label: Text(l10n.announceForwardTo),
                                      onPressed: () =>
                                          _forward(context, ref, a, g),
                                    )
                                  else
                                    Text(
                                      l10n.announceWaiting,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// The announcements area of one group: its members read what the group admin forwarded from
/// the community or wrote for them; the group admin can write new ones.
class GroupAnnouncementsScreen extends ConsumerWidget {
  const GroupAnnouncementsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(groupAnnouncementsProvider(groupId));
    final admin =
        ref
            .watch(myGroupsProvider)
            .valueOrNull
            ?.where((g) => g.id == groupId)
            .firstOrNull
            ?.isAdmin ??
        false;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.groupAnnouncementsTitle)),
      floatingActionButton: admin
          ? FloatingActionButton.extended(
              heroTag: null,
              key: const Key('announce-new'),
              icon: const Icon(Icons.campaign_outlined),
              label: Text(l10n.announceNew),
              onPressed: () async {
                final result = await _compose(
                  context,
                  heading: l10n.announceNewGroup,
                  help: l10n.announceNewGroupHelp,
                );
                if (result == null || !context.mounted) return;
                try {
                  await ref
                      .read(announcementsApiProvider)
                      .sendToGroup(
                        groupId,
                        title: result.title,
                        body: result.body,
                      );
                  ref.invalidate(groupAnnouncementsProvider(groupId));
                } catch (e) {
                  if (context.mounted) showError(context, e);
                }
              },
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(groupAnnouncementsProvider(groupId));
          await ref.read(groupAnnouncementsProvider(groupId).future);
        },
        child: list.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(groupErrorMessage(l10n, e))),
              ),
            ],
          ),
          data: (items) => items.isEmpty
              ? ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        l10n.groupAnnouncementsEmpty,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    for (final a in items)
                      _AnnouncementCard(
                        key: ValueKey('group-announcement-${a.id}'),
                        onDelete: admin
                            ? () => _deleteAnnouncement(context, ref, a.id, () {
                                ref.invalidate(
                                  groupAnnouncementsProvider(groupId),
                                );
                              })
                            : null,
                        title: a.title,
                        body: a.body,
                        meta: [
                          ?a.authorName,
                          _when(context, a.createdAt),
                          if (a.fromCommunity) l10n.announceFromCommunity,
                        ].join(' · '),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Asks, then deletes an announcement for everybody.
Future<void> _deleteAnnouncement(
  BuildContext context,
  WidgetRef ref,
  String id,
  VoidCallback done,
) async {
  final l10n = AppLocalizations.of(context);
  final ok = await confirm(
    context,
    title: l10n.announceDeleteTitle,
    body: l10n.announceDeleteBody,
    confirmLabel: l10n.delete,
    destructive: true,
  );
  if (!ok) return;
  try {
    await ref.read(announcementsApiProvider).delete(id);
    done();
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
