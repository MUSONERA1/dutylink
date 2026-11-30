import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../app/hero_banner.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../myduties/my_duties_api.dart';
import '../profile/profile.dart';
import 'request_types.dart';
import 'requests_api.dart';

/// "Sick", "On a break", or the name of a kind the admin made.
String requestKindLabel(
  AppLocalizations l10n,
  String kind, [
  String? typeName,
]) => switch (kind) {
  'SICK' => l10n.statusSick,
  'BREAK' => l10n.statusBreak,
  _ => typeName ?? kind,
};

IconData requestKindIcon(String kind) => switch (kind) {
  'SICK' => Icons.sick_outlined,
  'BREAK' => Icons.beach_access_outlined,
  _ => Icons.event_busy_outlined,
};

String requestStatusLabel(AppLocalizations l10n, String status) =>
    switch (status) {
      'PENDING' => l10n.requestPending,
      'APPROVED' => l10n.requestApproved,
      'REJECTED' => l10n.requestRejected,
      'CANCELLED' => l10n.requestCancelled,
      _ => l10n.requestEnded,
    };

String requestPeriod(BuildContext context, AvailabilityRequest r) {
  final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
  return '${fmt.format(r.startsOn)} – ${fmt.format(r.endsOn)}';
}

/// "My status" in one group: normal, sick or on a break; ask for sickness or a break; "I am back".
class MyStatusScreen extends ConsumerWidget {
  const MyStatusScreen({super.key, required this.groupId});

  final String groupId;

  void _refresh(WidgetRef ref) {
    ref.invalidate(myStatusProvider(groupId));
    ref.invalidate(myRequestsProvider(groupId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(myStatusProvider(groupId));
    final history = ref.watch(myRequestsProvider(groupId));
    final api = ref.read(requestsApiProvider);
    final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
    // The kinds the admin set up. Until they load (or on an older server) Sick and Break are sent
    // the old way; once loaded, a kind the admin turned off has no button.
    final types = ref.watch(requestTypesProvider(groupId)).valueOrNull;
    RequestType? builtIn(String kind) =>
        types?.where((t) => t.kind == kind).firstOrNull;
    final sickType = builtIn('SICK');
    final breakType = builtIn('BREAK');
    final others = [
      for (final t in types ?? const <RequestType>[])
        if (t.kind == 'OTHER' && t.active) t,
    ];

    Future<void> guard(Future<void> Function() action) async {
      try {
        await action();
        _refresh(ref);
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.myStatusTitle)),
      body: RefreshIndicator(
        onRefresh: () async => _refresh(ref),
        child: ListView(
          children: [
            status.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: Text(groupErrorMessage(l10n, e)),
              ),
              data: (s) => HeroBanner(
                children: [
                  Text(
                    s.isNormal
                        ? l10n.statusNormal
                        : requestKindLabel(l10n, s.status, s.typeName),
                    key: const Key('current-status'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const AccentBar(),
                  const SizedBox(height: 8),
                  if (!s.isNormal && s.endsOn != null)
                    Text(
                      l10n.statusUntil(fmt.format(s.endsOn!)),
                      style: const TextStyle(color: white),
                    ),
                  if (s.backRequested)
                    Text(
                      l10n.statusBackWaiting,
                      key: const Key('back-waiting'),
                      style: const TextStyle(color: white),
                    ),
                  if (s.pendingRequestId != null)
                    Text(
                      l10n.statusRequestWaiting,
                      key: const Key('request-waiting'),
                      style: const TextStyle(color: white),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (sickType?.active ?? true)
                    FilledButton.icon(
                      style: compactButton,
                      key: const Key('im-sick'),
                      onPressed: () => showRequestForm(
                        context,
                        ref,
                        groupId: groupId,
                        kind: 'SICK',
                        type: sickType,
                        onDone: () => _refresh(ref),
                      ),
                      icon: const Icon(Icons.sick_outlined),
                      label: Text(l10n.statusImSick),
                    ),
                  if (breakType?.active ?? true)
                    OutlinedButton.icon(
                      key: const Key('request-break'),
                      onPressed: () => showRequestForm(
                        context,
                        ref,
                        groupId: groupId,
                        kind: 'BREAK',
                        type: breakType,
                        onDone: () => _refresh(ref),
                      ),
                      icon: const Icon(Icons.beach_access_outlined),
                      label: Text(l10n.statusRequestBreak),
                    ),
                  for (final t in others)
                    OutlinedButton.icon(
                      key: Key('request-kind-${t.name}'),
                      onPressed: () => showRequestForm(
                        context,
                        ref,
                        groupId: groupId,
                        kind: t.kind,
                        type: t,
                        onDone: () => _refresh(ref),
                      ),
                      icon: const Icon(Icons.event_busy_outlined),
                      label: Text(t.name),
                    ),
                  if (status.valueOrNull != null &&
                      !status.valueOrNull!.isNormal &&
                      !status.valueOrNull!.backRequested)
                    OutlinedButton.icon(
                      key: const Key('im-back'),
                      onPressed: () => guard(
                        () => api.iAmBack(status.valueOrNull!.requestId!),
                      ),
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(l10n.statusImBack),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                l10n.statusHistory,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            history.when(
              loading: () => const SizedBox.shrink(),
              error: (e, _) => Text(groupErrorMessage(l10n, e)),
              data: (all) => all.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(l10n.statusNoHistory),
                    )
                  : Column(
                      children: [
                        for (final r in all)
                          ListTile(
                            key: Key('request-${r.id}'),
                            leading: Icon(requestKindIcon(r.kind)),
                            title: Text(
                              '${requestKindLabel(l10n, r.kind, r.typeName)} · ${requestPeriod(context, r)}',
                            ),
                            subtitle: Text(
                              [
                                requestStatusLabel(l10n, r.status),
                                if (r.decisionComment != null)
                                  r.decisionComment!,
                              ].join(' · '),
                            ),
                            trailing: r.pending
                                ? TextButton(
                                    key: Key('cancel-${r.id}'),
                                    onPressed: () =>
                                        guard(() => api.cancel(r.id)),
                                    child: Text(l10n.cancel),
                                  )
                                : null,
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The form for "I am sick", "Request a break" or a kind the admin made: dates, a note and (for
/// sickness) a photo. With [type] the request goes to the people chosen to confirm that kind.
Future<void> showRequestForm(
  BuildContext context,
  WidgetRef ref, {
  required String groupId,
  required String kind,
  RequestType? type,
  required VoidCallback onDone,
  DateTime? today,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: _RequestForm(
      groupId: groupId,
      kind: kind,
      type: type,
      onDone: onDone,
      today: today,
    ),
  ),
);

class _RequestForm extends ConsumerStatefulWidget {
  const _RequestForm({
    required this.groupId,
    required this.kind,
    this.type,
    required this.onDone,
    this.today,
  });

  final String groupId;
  final String kind;
  final RequestType? type;
  final VoidCallback onDone;
  final DateTime? today;

  @override
  ConsumerState<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends ConsumerState<_RequestForm> {
  final _note = TextEditingController();
  late DateTime _from = _today();
  late DateTime _to = _today().add(const Duration(days: 2));
  Uint8List? _photo;
  bool _saving = false;

  DateTime _today() {
    final t = widget.today ?? DateTime.now();
    return DateTime.utc(t.year, t.month, t.day);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick(bool start) async {
    final now = _today();
    final d = await showDatePicker(
      context: context,
      initialDate: start ? _from : _to,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (d == null) return;
    final day = DateTime.utc(d.year, d.month, d.day);
    setState(() {
      if (start) {
        _from = day;
        if (_to.isBefore(_from)) _to = _from;
      } else {
        _to = day.isBefore(_from) ? _from : day;
      }
    });
  }

  Future<void> _photoPick() async {
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (f == null) return;
    final bytes = await f.readAsBytes();
    if (mounted) setState(() => _photo = bytes);
  }

  Future<void> _send() async {
    setState(() => _saving = true);
    final api = ref.read(requestsApiProvider);
    try {
      String? path;
      if (_photo != null) {
        final me = ref.read(profileProvider).valueOrNull;
        if (me != null) {
          path = await api.uploadMedical(widget.groupId, me.id, _photo!);
        }
      }
      final note = _note.text.trim().isEmpty ? null : _note.text.trim();
      if (widget.type != null) {
        await ref
            .read(requestTypesApiProvider)
            .send(
              widget.type!.id,
              from: _from,
              to: _to,
              note: note,
              medicalPath: path,
            );
      } else {
        await api.create(
          widget.groupId,
          kind: widget.kind,
          from: _from,
          to: _to,
          note: note,
          medicalPath: path,
        );
      }
      ref.invalidate(notificationsProvider);
      widget.onDone();
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).requestSent)),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fmt = DateFormat.yMMMEd(Localizations.localeOf(context).toString());
    final sick = widget.kind == 'SICK';
    final other = widget.kind != 'SICK' && widget.kind != 'BREAK';
    final approvers = widget.type?.approvers ?? const [];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              other
                  ? (widget.type?.name ?? widget.kind)
                  : (sick ? l10n.statusImSick : l10n.statusRequestBreak),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              other
                  ? l10n.requestOtherHelp
                  : (sick ? l10n.requestSickHelp : l10n.requestBreakHelp),
            ),
            if (approvers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.requestTypeConfirmedBy(
                    approvers.map((a) => a.name).join(', '),
                  ),
                  key: const Key('request-confirmed-by'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ListTile(
              key: const Key('request-from'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: Text(l10n.requestFrom),
              subtitle: Text(fmt.format(_from)),
              onTap: () => _pick(true),
            ),
            ListTile(
              key: const Key('request-to'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_available),
              title: Text(l10n.requestTo),
              subtitle: Text(fmt.format(_to)),
              onTap: () => _pick(false),
            ),
            TextField(
              key: const Key('request-note'),
              controller: _note,
              maxLines: 2,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: other
                    ? l10n.requestNoteOther
                    : (sick ? l10n.requestNoteSick : l10n.requestNoteBreak),
              ),
            ),
            if (sick)
              OutlinedButton.icon(
                key: const Key('request-photo'),
                onPressed: _photoPick,
                icon: const Icon(Icons.attach_file),
                label: Text(
                  _photo == null
                      ? l10n.requestAddPhoto
                      : l10n.requestPhotoAdded,
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('request-send'),
              onPressed: _saving ? null : _send,
              child: Text(l10n.requestSend),
            ),
          ],
        ),
      ),
    );
  }
}
