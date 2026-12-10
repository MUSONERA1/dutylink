import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../profile/avatar_view.dart';
import 'my_status_screen.dart';
import 'requests_api.dart';
import '../../core/pictures.dart';

/// Where a request stands, as both sides read it: waiting, received (waiting for an answer),
/// confirmed, rejected, cancelled or ended.
(String, Tone) requestStatusOf(AppLocalizations l10n, AvailabilityRequest r) =>
    switch (r.status) {
      'PENDING' when r.receivedAt != null => (
        l10n.formStatusReceived,
        Tone.sky,
      ),
      'PENDING' => (l10n.formStatusWaiting, Tone.warn),
      'APPROVED' => (l10n.formStatusConfirmed, Tone.ok),
      'REJECTED' => (l10n.formStatusRejected, Tone.bad),
      'CANCELLED' => (l10n.requestCancelled, Tone.neutral),
      _ => (l10n.requestEnded, Tone.neutral),
    };

/// One filled form: who sent it and when, where it stands, the answers, the reason of a rejection
/// and the feedback. With [canAnswer] (the admin and the people who confirm the form) a bar at the
/// bottom confirms, rejects, marks it received or sends feedback, each through a small window.
class RequestDetailScreen extends ConsumerStatefulWidget {
  const RequestDetailScreen({
    super.key,
    required this.groupId,
    required this.request,
    this.canAnswer = false,
  });

  final String groupId;
  final AvailabilityRequest request;
  final bool canAnswer;

  @override
  ConsumerState<RequestDetailScreen> createState() =>
      _RequestDetailScreenState();
}

class _RequestDetailScreenState extends ConsumerState<RequestDetailScreen> {
  final _urls = <String, String?>{};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final api = ref.read(requestsApiProvider);
    final r = widget.request;
    for (final path in [
      ?r.medicalPath,
      for (final a in r.answers)
        if (a.type == 'PHOTO') a.value,
    ]) {
      api.medicalUrl(path).then((u) {
        if (mounted) setState(() => _urls[path] = u);
      });
    }
  }

  AvailabilityRequest get _current {
    final list = widget.canAnswer
        ? ref.watch(requestsInboxProvider(widget.groupId)).valueOrNull
        : ref.watch(myRequestsProvider(widget.groupId)).valueOrNull;
    return list?.where((x) => x.id == widget.request.id).firstOrNull ??
        widget.request;
  }

  Future<void> _do(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      ref.invalidate(requestsInboxProvider(widget.groupId));
      ref.invalidate(pendingRequestCountProvider(widget.groupId));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(done)));
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// A small window with a text box; returns the text, or null when left.
  Future<String?> _ask({
    required String title,
    String? body,
    required String label,
    required String send,
    required String fieldKey,
    required String sendKey,
  }) => showDialog<String>(
    context: context,
    builder: (ctx) => _TextDialog(
      title: title,
      body: body,
      label: label,
      send: send,
      fieldKey: fieldKey,
      sendKey: sendKey,
    ),
  );

  Future<void> _confirm(AvailabilityRequest r) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.verified_outlined, color: statusOk),
        title: Text(l10n.formConfirmTitle),
        content: Text(l10n.formConfirmBody(r.displayName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('confirm-ok'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.formConfirm),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _do(
      () => ref.read(requestsApiProvider).decide(r.id, approve: true),
      l10n.formConfirmedDone,
    );
  }

  Future<void> _reject(AvailabilityRequest r) async {
    final l10n = AppLocalizations.of(context);
    final reason = await _ask(
      title: l10n.formRejectTitle,
      body: l10n.formRejectBody(r.displayName),
      label: l10n.formRejectReason,
      send: l10n.formSaveAndSend,
      fieldKey: 'decision-comment',
      sendKey: 'reject-send',
    );
    if (reason == null) return;
    await _do(
      () => ref
          .read(requestsApiProvider)
          .decide(r.id, approve: false, comment: reason),
      l10n.formRejectedDone,
    );
  }

  Future<void> _received(AvailabilityRequest r) async {
    final l10n = AppLocalizations.of(context);
    // Already received: the same button now writes the feedback.
    if (r.received) return _feedback(r);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.mark_email_read_outlined, color: sky),
        title: Text(l10n.formReceivedTitle),
        content: Text(l10n.formReceivedBody(r.displayName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('received-ok'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.formReceived),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _do(
      () => ref.read(requestsApiProvider).markReceived(r.id),
      l10n.formReceivedDone,
    );
  }

  Future<void> _feedback(AvailabilityRequest r) async {
    final l10n = AppLocalizations.of(context);
    final text = await _ask(
      title: l10n.formFeedbackTitle,
      body: l10n.formFeedbackBody(r.displayName),
      label: l10n.formFeedback,
      send: l10n.formSend,
      fieldKey: 'feedback-text',
      sendKey: 'feedback-send',
    );
    if (text == null) return;
    await _do(
      () => ref.read(requestsApiProvider).sendFeedback(r.id, text),
      l10n.formFeedbackSent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final r = _current;
    final (status, tone) = requestStatusOf(l10n, r);
    final api = ref.read(requestsApiProvider);

    Widget photo(String path) => _urls[path] == null
        ? Text(l10n.formPhotoChosen, key: const Key('detail-photo'))
        : ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image(
              image: StoredNetworkImage(_urls[path]!),
              height: 200,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Text(l10n.formPhotoChosen),
            ),
          );

    return Scaffold(
      appBar: AppBar(title: Text(requestKindLabel(l10n, r.kind, r.typeName))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          SurfaceCard(
            child: Row(
              children: [
                AvatarView(
                  name: r.displayName,
                  photoPath: r.userPhoto,
                  radius: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${r.displayName}${r.rankTitle == null ? '' : ' · ${r.rankTitle}'}',
                        style: text.titleMedium,
                      ),
                      if (r.createdAt != null)
                        Text(
                          l10n.formSentOn(
                            DateFormat.yMMMd(
                              locale,
                            ).add_Hm().format(r.createdAt!),
                          ),
                          style: text.bodySmall?.copyWith(color: textMuted),
                        ),
                      const SizedBox(height: 6),
                      Pill(
                        key: const Key('detail-status'),
                        label: status,
                        tone: tone,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (r.hasDays) ...[
            const SizedBox(height: 12),
            _Line(label: l10n.formDays, value: requestPeriod(context, r)),
          ],
          for (final (i, a) in r.answers.indexed)
            Padding(
              key: Key('detail-answer-$i'),
              padding: const EdgeInsets.only(top: 12),
              child: a.type == 'FILE'
                  ? _FileLine(label: a.label, path: a.value)
                  : a.type == 'PHOTO'
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.label,
                          style: text.bodySmall?.copyWith(color: textMuted),
                        ),
                        const SizedBox(height: 4),
                        photo(a.value),
                      ],
                    )
                  : _Line(label: a.label, value: answerText(context, l10n, a)),
            ),
          if (r.note != null) ...[
            const SizedBox(height: 12),
            _Line(label: l10n.requestNoteOther, value: r.note!),
          ],
          if (r.medicalPath != null) ...[
            const SizedBox(height: 12),
            photo(r.medicalPath!),
          ],
          if (r.decisionComment != null) ...[
            const SizedBox(height: 16),
            Container(
              key: const Key('detail-decision'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: toneColors(tone).$2,
                borderRadius: BorderRadius.circular(Radii.m),
              ),
              child: Text(
                r.status == 'REJECTED'
                    ? l10n.formRejectedBecause(r.decisionComment!)
                    : '${r.decidedByName ?? ''}: ${r.decisionComment}',
              ),
            ),
          ],
          if (r.feedback.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(l10n.formFeedbackHeading, style: text.titleMedium),
            for (final (i, f) in r.feedback.indexed)
              Padding(
                key: Key('feedback-$i'),
                padding: const EdgeInsets.only(top: 8),
                child: SurfaceCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          f.name,
                          if (f.at != null)
                            DateFormat.MMMd(locale).add_Hm().format(f.at!),
                        ].join(' · '),
                        style: text.labelMedium?.copyWith(color: textMuted),
                      ),
                      const SizedBox(height: 4),
                      Text(f.body),
                    ],
                  ),
                ),
              ),
          ],
          if (widget.canAnswer && r.status == 'APPROVED' && r.hasDays) ...[
            const SizedBox(height: 20),
            OutlinedButton(
              key: const Key('end-status'),
              onPressed: _busy
                  ? null
                  : () => _do(() => api.end(r.id), l10n.formEndedDone),
              child: Text(
                r.backRequested ? l10n.inboxConfirmBack : l10n.inboxEndNow,
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: widget.canAnswer
          ? SafeArea(
              child: Container(
                decoration: BoxDecoration(
                  color: white,
                  border: Border(top: BorderSide(color: cardBorder)),
                ),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    _Action(
                      key: const Key('approve'),
                      icon: Icons.verified_outlined,
                      label: l10n.formConfirm,
                      color: statusOk,
                      onTap: r.pending && !_busy ? () => _confirm(r) : null,
                    ),
                    _Action(
                      key: const Key('reject'),
                      icon: Icons.block_rounded,
                      label: l10n.formReject,
                      color: statusBad,
                      onTap: r.pending && !_busy ? () => _reject(r) : null,
                    ),
                    _Action(
                      key: const Key('received'),
                      icon: r.received
                          ? Icons.mark_email_read_rounded
                          : Icons.mark_email_read_outlined,
                      label: l10n.formReceived,
                      color: sky,
                      onTap: r.pending && !_busy ? () => _received(r) : null,
                    ),
                    _Action(
                      key: const Key('feedback'),
                      icon: Icons.rate_review_outlined,
                      label: l10n.formFeedback,
                      color: navy,
                      onTap: _busy ? null : () => _feedback(r),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall?.copyWith(color: textMuted)),
        const SizedBox(height: 2),
        Text(value, style: text.bodyLarge),
      ],
    );
  }
}

/// One button of the bottom bar: an icon over its name; greyed when it does not apply.
class _Action extends StatelessWidget {
  const _Action({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = onTap == null ? borderSoft : color;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.m),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: c),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: c,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A window with a title, a line of explanation and a text box that must not be left empty.
class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    this.body,
    required this.label,
    required this.send,
    required this.fieldKey,
    required this.sendKey,
  });

  final String title;
  final String? body;
  final String label;
  final String send;
  final String fieldKey;
  final String sendKey;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.body != null) Text(widget.body!),
          const SizedBox(height: 8),
          TextField(
            key: Key(widget.fieldKey),
            controller: _text,
            autofocus: true,
            minLines: 2,
            maxLines: 6,
            maxLength: 1000,
            decoration: InputDecoration(
              labelText: widget.label,
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: Key(widget.sendKey),
          onPressed: () {
            final t = _text.text.trim();
            if (t.isEmpty) {
              setState(() => _error = l10n.formWriteSomething);
              return;
            }
            Navigator.pop(context, t);
          },
          child: Text(widget.send),
        ),
      ],
    );
  }
}

/// An attached file: its name, and a button that opens it in the phone's own viewer.
class _FileLine extends ConsumerWidget {
  const _FileLine({required this.label, required this.path});

  final String label;
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall?.copyWith(color: textMuted)),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          key: Key('open-file-$path'),
          icon: const Icon(Icons.attach_file_rounded),
          label: Text(
            attachmentName(path),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onPressed: () async {
            final url = await ref.read(requestsApiProvider).medicalUrl(path);
            if (url == null) {
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(l10n.formFileNotOpened)));
              }
              return;
            }
            await launchUrl(
              Uri.parse(url),
              mode: LaunchMode.externalApplication,
            );
          },
        ),
      ],
    );
  }
}
