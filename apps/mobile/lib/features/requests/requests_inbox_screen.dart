import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../profile/avatar_view.dart';
import 'my_status_screen.dart';
import 'request_detail_screen.dart';
import 'request_types.dart';
import 'requests_api.dart';

/// The requests inbox for people who handle requests: waiting (and received), then decided.
class RequestsInboxScreen extends ConsumerWidget {
  const RequestsInboxScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.tileRequests),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.inboxWaiting),
              Tab(text: l10n.inboxDecided),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ResponsesList(groupId: groupId, waiting: true),
            ResponsesList(groupId: groupId, waiting: false),
          ],
        ),
      ),
    );
  }
}

/// The filled forms I may answer, for one form or all: the waiting ones (new, received, or "I am
/// back") or the decided ones. Each opens with its answers and the confirm / reject / received /
/// feedback bar.
class ResponsesList extends ConsumerStatefulWidget {
  const ResponsesList({super.key, required this.groupId, this.waiting});

  final String groupId;

  /// true: only waiting; false: only decided; null: all.
  final bool? waiting;

  @override
  ConsumerState<ResponsesList> createState() => _ResponsesListState();
}

class _ResponsesListState extends ConsumerState<ResponsesList> {
  /// The form shown (null: all of them).
  String? _form;

  bool _isWaiting(AvailabilityRequest r) =>
      r.pending || (r.status == 'APPROVED' && r.backRequested);

  bool _shown(AvailabilityRequest r, String? form) =>
      (widget.waiting == null || _isWaiting(r) == widget.waiting) &&
      (form == null || r.typeId == form);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final inbox = ref.watch(requestsInboxProvider(widget.groupId));
    final forms =
        ref.watch(requestTypesProvider(widget.groupId)).valueOrNull ??
        const <RequestType>[];
    return inbox.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
      data: (all) {
        final items = all.where((r) => _shown(r, _form)).toList();
        return RefreshIndicator(
          onRefresh: () async =>
              ref.refresh(requestsInboxProvider(widget.groupId).future),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              if (forms.isNotEmpty)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Row(
                    children: [
                      for (final (id, name) in <(String?, String)>[
                        (null, l10n.chatFilterAll),
                        for (final f in forms) (f.id, f.name),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            key: Key('responses-filter-${id ?? 'all'}'),
                            label: Text(
                              '$name (${all.where((r) => _shown(r, id)).length})',
                            ),
                            selected: _form == id,
                            onSelected: (_) => setState(() => _form = id),
                          ),
                        ),
                    ],
                  ),
                ),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      widget.waiting == false
                          ? l10n.inboxNoneDecided
                          : l10n.inboxNoneWaiting,
                    ),
                  ),
                ),
              for (final r in items)
                ListTile(
                  key: Key('inbox-${r.id}'),
                  leading: AvatarView(
                    name: r.displayName,
                    photoPath: r.userPhoto,
                    radius: 20,
                  ),
                  title: Text(
                    '${r.displayName} · ${requestKindLabel(l10n, r.kind, r.typeName)}',
                  ),
                  subtitle: Text(
                    [
                      requestPeriod(context, r),
                      if (r.createdAt != null && !r.hasDays)
                        DateFormat.MMMd(locale).format(r.createdAt!),
                      if (r.backRequested && r.status == 'APPROVED')
                        l10n.inboxSaysBack,
                    ].where((p) => p.isNotEmpty).join(' · '),
                  ),
                  trailing: Pill(
                    label: requestStatusOf(l10n, r).$1,
                    tone: requestStatusOf(l10n, r).$2,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => RequestDetailScreen(
                        groupId: widget.groupId,
                        request: r,
                        canAnswer: true,
                      ),
                    ),
                  ),
                ),
              if (items.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.formResponsesHelp,
                    style: text.bodySmall?.copyWith(color: textMuted),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
