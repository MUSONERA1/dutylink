import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import 'my_status_screen.dart';
import 'requests_api.dart';

/// The requests inbox for people who handle requests: waiting, then decided.
class RequestsInboxScreen extends ConsumerWidget {
  const RequestsInboxScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final inbox = ref.watch(requestsInboxProvider(groupId));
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
        body: inbox.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
          data: (all) {
            // Waiting: new requests and approved ones where the person says they are back.
            final waiting = all
                .where(
                  (r) =>
                      r.pending || (r.status == 'APPROVED' && r.backRequested),
                )
                .toList();
            final decided = all.where((r) => !waiting.contains(r)).toList();
            return TabBarView(
              children: [
                _List(
                  groupId: groupId,
                  items: waiting,
                  empty: l10n.inboxNoneWaiting,
                ),
                _List(
                  groupId: groupId,
                  items: decided,
                  empty: l10n.inboxNoneDecided,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _List extends ConsumerWidget {
  const _List({
    required this.groupId,
    required this.items,
    required this.empty,
  });

  final String groupId;
  final List<AvailabilityRequest> items;
  final String empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (items.isEmpty) {
      return Center(child: Text(empty));
    }
    return RefreshIndicator(
      onRefresh: () async => ref.refresh(requestsInboxProvider(groupId).future),
      child: ListView(
        children: [
          for (final r in items)
            ListTile(
              key: Key('inbox-${r.id}'),
              leading: Icon(requestKindIcon(r.kind), color: navy),
              title: Text(
                '${r.displayName} · ${requestKindLabel(l10n, r.kind, r.typeName)}',
              ),
              subtitle: Text(
                [
                  requestPeriod(context, r),
                  if (r.backRequested && r.status == 'APPROVED')
                    l10n.inboxSaysBack,
                  if (!r.pending) requestStatusLabel(l10n, r.status),
                ].where((p) => p.isNotEmpty).join(' · '),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  showRequestDetail(context, ref, groupId: groupId, request: r),
            ),
        ],
      ),
    );
  }
}

Future<void> showRequestDetail(
  BuildContext context,
  WidgetRef ref, {
  required String groupId,
  required AvailabilityRequest request,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: _Detail(groupId: groupId, request: request),
  ),
);

class _Detail extends ConsumerStatefulWidget {
  const _Detail({required this.groupId, required this.request});

  final String groupId;
  final AvailabilityRequest request;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  final _comment = TextEditingController();
  bool _busy = false;
  String? _photoUrl;

  /// Links to the photos given as answers, by their path.
  final _answerUrls = <String, String?>{};

  @override
  void initState() {
    super.initState();
    final api = ref.read(requestsApiProvider);
    final path = widget.request.medicalPath;
    if (path != null) {
      api.medicalUrl(path).then((u) {
        if (mounted) setState(() => _photoUrl = u);
      });
    }
    for (final a in widget.request.answers) {
      if (a.type != 'PHOTO') continue;
      api.medicalUrl(a.value).then((u) {
        if (mounted) setState(() => _answerUrls[a.value] = u);
      });
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  /// Read when the button is pressed, not when the screen was built.
  String? get _typedComment =>
      _comment.text.trim().isEmpty ? null : _comment.text.trim();

  Future<void> _do(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      ref.invalidate(requestsInboxProvider(widget.groupId));
      ref.invalidate(pendingRequestCountProvider(widget.groupId));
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
    final r = widget.request;
    final api = ref.read(requestsApiProvider);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${r.displayName}${r.rankTitle == null ? '' : ' · ${r.rankTitle}'}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(requestTitle(context, l10n, r)),
            // The answers to the questions of the form.
            for (final (i, a) in r.answers.indexed)
              Padding(
                key: Key('detail-answer-$i'),
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.label,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: textMuted),
                    ),
                    if (a.type == 'PHOTO')
                      _answerUrls[a.value] == null
                          ? Text(l10n.formPhotoChosen)
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                _answerUrls[a.value]!,
                                height: 180,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    Text(l10n.formPhotoChosen),
                              ),
                            )
                    else
                      Text(
                        answerText(context, l10n, a),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                  ],
                ),
              ),
            if (r.note != null) ...[
              const SizedBox(height: 8),
              Text(r.note!, key: const Key('detail-note')),
            ],
            if (r.medicalPath != null) ...[
              const SizedBox(height: 8),
              if (_photoUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    _photoUrl!,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Text(l10n.requestPhotoAdded),
                  ),
                )
              else
                Text(l10n.requestHasPhoto, key: const Key('detail-photo')),
            ],
            if (r.decisionComment != null) ...[
              const SizedBox(height: 8),
              Text('${r.decidedByName ?? ''}: ${r.decisionComment}'),
            ],
            const SizedBox(height: 12),
            if (r.pending) ...[
              TextField(
                key: const Key('decision-comment'),
                controller: _comment,
                maxLength: 500,
                decoration: InputDecoration(labelText: l10n.inboxComment),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: compactButton,
                      key: const Key('reject'),
                      onPressed: _busy
                          ? null
                          : () => _do(
                              () => api.decide(
                                r.id,
                                approve: false,
                                comment: _typedComment,
                              ),
                            ),
                      child: Text(l10n.inboxReject),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      key: const Key('approve'),
                      onPressed: _busy
                          ? null
                          : () => _do(
                              () => api.decide(
                                r.id,
                                approve: true,
                                comment: _typedComment,
                              ),
                            ),
                      child: Text(l10n.inboxApprove),
                    ),
                  ),
                ],
              ),
            ] else if (r.status == 'APPROVED' && r.hasDays)
              FilledButton(
                key: const Key('end-status'),
                onPressed: _busy ? null : () => _do(() => api.end(r.id)),
                child: Text(
                  r.backRequested ? l10n.inboxConfirmBack : l10n.inboxEndNow,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
