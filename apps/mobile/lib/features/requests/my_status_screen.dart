import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../app/hero_banner.dart';
import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../duties/routine.dart';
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
  _ => Icons.assignment_outlined,
};

String requestStatusLabel(AppLocalizations l10n, String status) =>
    switch (status) {
      'PENDING' => l10n.requestPending,
      'APPROVED' => l10n.requestApproved,
      'REJECTED' => l10n.requestRejected,
      'CANCELLED' => l10n.requestCancelled,
      _ => l10n.requestEnded,
    };

/// "Dec 7 – Dec 9"; empty for a form that asks for no days.
String requestPeriod(BuildContext context, AvailabilityRequest r) {
  if (!r.hasDays) return '';
  final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
  return '${fmt.format(r.startsOn!)} – ${fmt.format(r.endsOn!)}';
}

/// The kind of a request and its days, when it has days.
String requestTitle(
  BuildContext context,
  AppLocalizations l10n,
  AvailabilityRequest r,
) => [
  requestKindLabel(l10n, r.kind, r.typeName),
  requestPeriod(context, r),
].where((p) => p.isNotEmpty).join(' · ');

/// An answer as people read it: yes/no and dates in words.
String answerText(BuildContext context, AppLocalizations l10n, FormAnswer a) =>
    switch (a.type) {
      'YES_NO' => a.value == 'true' ? l10n.formYes : l10n.formNo,
      'DATE' => switch (DateTime.tryParse(a.value)) {
        final d? => DateFormat.yMMMd(
          Localizations.localeOf(context).toString(),
        ).format(d),
        null => a.value,
      },
      _ => a.value,
    };

/// "My status" in one group: normal or away; the forms the admin made, to send a request; "I am back".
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
    // The kinds the admin made for this group, one button each; a kind turned off has none.
    final types = ref.watch(requestTypesProvider(groupId)).valueOrNull;
    final kinds = [
      for (final t in types ?? const <RequestType>[])
        if (t.active) t,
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
                      color: onBrand,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const AccentBar(),
                  const SizedBox(height: 8),
                  if (!s.isNormal && s.endsOn != null)
                    Text(
                      l10n.statusUntil(fmt.format(s.endsOn!)),
                      style: const TextStyle(color: onBrand),
                    ),
                  if (s.backRequested)
                    Text(
                      l10n.statusBackWaiting,
                      key: const Key('back-waiting'),
                      style: const TextStyle(color: onBrand),
                    ),
                  if (s.pendingRequestId != null)
                    Text(
                      l10n.statusRequestWaiting,
                      key: const Key('request-waiting'),
                      style: const TextStyle(color: onBrand),
                    ),
                ],
              ),
            ),
            if (status.valueOrNull != null &&
                !status.valueOrNull!.isNormal &&
                !status.valueOrNull!.backRequested)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: OutlinedButton.icon(
                  key: const Key('im-back'),
                  onPressed: () =>
                      guard(() => api.iAmBack(status.valueOrNull!.requestId!)),
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(l10n.statusImBack),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                l10n.requestFormsSend,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (types != null && kinds.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  l10n.statusNoKinds,
                  key: const Key('no-kinds'),
                  style: TextStyle(color: textMuted),
                ),
              ),
            for (final t in kinds)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: SurfaceCard(
                  key: Key('request-kind-${t.name}'),
                  padding: const EdgeInsets.all(12),
                  onTap: () => showRequestForm(
                    context,
                    ref,
                    groupId: groupId,
                    type: t,
                    onDone: () => _refresh(ref),
                  ),
                  child: Row(
                    children: [
                      const IconTile(Icons.assignment_outlined, tone: Tone.sky),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (t.description != null)
                              Text(
                                t.description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: textMuted),
                              ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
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
                            title: Text(requestTitle(context, l10n, r)),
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

/// A form the admin made, filled in by a member: the days (when the form asks for them), the answers
/// to its questions and a note. It goes to the people chosen to confirm the form.
Future<void> showRequestForm(
  BuildContext context,
  WidgetRef ref, {
  required String groupId,
  required RequestType type,
  required VoidCallback onDone,
  DateTime? today,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: _RequestForm(
      groupId: groupId,
      type: type,
      onDone: onDone,
      today: today,
    ),
  ),
);

class _RequestForm extends ConsumerStatefulWidget {
  const _RequestForm({
    required this.groupId,
    required this.type,
    required this.onDone,
    this.today,
  });

  final String groupId;
  final RequestType type;
  final VoidCallback onDone;
  final DateTime? today;

  @override
  ConsumerState<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends ConsumerState<_RequestForm> {
  final _note = TextEditingController();
  late DateTime _from = _today();
  late DateTime _to = _today().add(const Duration(days: 2));

  /// Typed answers (short answer, paragraph, number), by question id.
  late final _typed = {
    for (final q in widget.type.fields)
      if (q.type == 'TEXT' || q.type == 'LONG_TEXT' || q.type == 'NUMBER')
        q.id: TextEditingController(),
  };

  /// Chosen answers (date, yes/no, one of a list), by question id.
  final _chosen = <String, String>{};
  final _photos = <String, Uint8List>{};
  String? _error;
  bool _saving = false;

  DateTime _today() {
    final t = widget.today ?? DateTime.now();
    return DateTime.utc(t.year, t.month, t.day);
  }

  @override
  void dispose() {
    _note.dispose();
    for (final c in _typed.values) {
      c.dispose();
    }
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

  Future<void> _pickDate(FormQuestion q) async {
    final now = _today();
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_chosen[q.id] ?? '') ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
    if (d == null) return;
    setState(
      () => _chosen[q.id] = isoDay(DateTime.utc(d.year, d.month, d.day)),
    );
  }

  Future<void> _pickPhoto(FormQuestion q) async {
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (f == null) return;
    final bytes = await f.readAsBytes();
    if (mounted) setState(() => _photos[q.id] = bytes);
  }

  bool _answered(FormQuestion q) {
    if (q.type == 'PHOTO') return _photos.containsKey(q.id);
    final typed = _typed[q.id];
    if (typed != null) return typed.text.trim().isNotEmpty;
    return _chosen.containsKey(q.id);
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    for (final q in widget.type.fields) {
      if (q.required && !_answered(q)) {
        setState(() => _error = l10n.formAnswerMissing(q.label));
        return;
      }
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final api = ref.read(requestsApiProvider);
    try {
      final answers = <String, String>{
        for (final e in _typed.entries)
          if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim(),
        ..._chosen,
      };
      if (_photos.isNotEmpty) {
        final me = ref.read(profileProvider).valueOrNull;
        if (me != null) {
          for (final e in _photos.entries) {
            answers[e.key] = await api.uploadMedical(
              widget.groupId,
              me.id,
              e.value,
            );
          }
        }
      }
      final note = _note.text.trim().isEmpty ? null : _note.text.trim();
      final days = widget.type.asksDates;
      await ref
          .read(requestTypesApiProvider)
          .send(
            widget.type.id,
            from: days ? _from : null,
            to: days ? _to : null,
            note: note,
            answers: answers,
          );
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

  Widget _question(AppLocalizations l10n, FormQuestion q) {
    final text = Theme.of(context).textTheme;
    final label = q.required ? '${q.label} *' : q.label;
    final key = Key('answer-${q.id}');
    switch (q.type) {
      case 'TEXT' || 'LONG_TEXT' || 'NUMBER':
        return TextField(
          key: key,
          controller: _typed[q.id],
          maxLength: switch (q.type) {
            'LONG_TEXT' => 1000,
            'NUMBER' => 15,
            _ => 200,
          },
          minLines: 1,
          maxLines: q.type == 'LONG_TEXT' ? 5 : 1,
          keyboardType: q.type == 'NUMBER'
              ? const TextInputType.numberWithOptions(decimal: true)
              : null,
          decoration: InputDecoration(labelText: label),
        );
      case 'DATE':
        final v = _chosen[q.id];
        return ListTile(
          key: key,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event_outlined),
          title: Text(label),
          subtitle: Text(
            v == null
                ? l10n.formChooseDate
                : answerText(
                    context,
                    l10n,
                    FormAnswer(label: '', type: 'DATE', value: v),
                  ),
          ),
          onTap: () => _pickDate(q),
        );
      case 'PHOTO':
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text.bodyLarge),
              const SizedBox(height: 4),
              OutlinedButton.icon(
                key: key,
                onPressed: () => _pickPhoto(q),
                icon: Icon(
                  _photos.containsKey(q.id)
                      ? Icons.check_circle_outline
                      : Icons.photo_camera_outlined,
                ),
                label: Text(
                  _photos.containsKey(q.id)
                      ? l10n.formPhotoChosen
                      : l10n.formChoosePhoto,
                ),
              ),
            ],
          ),
        );
      default:
        // Yes or no, or one of a list: chips to tap.
        final options = q.type == 'YES_NO'
            ? [('true', l10n.formYes), ('false', l10n.formNo)]
            : [for (final o in q.options) (o, o)];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text.bodyLarge),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final (value, shown) in options)
                    ChoiceChip(
                      key: Key('answer-${q.id}-$value'),
                      label: Text(shown),
                      selected: _chosen[q.id] == value,
                      onSelected: (on) => setState(() {
                        if (on) {
                          _chosen[q.id] = value;
                        } else {
                          _chosen.remove(q.id);
                        }
                      }),
                    ),
                ],
              ),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fmt = DateFormat.yMMMEd(Localizations.localeOf(context).toString());
    final type = widget.type;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(type.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              type.description ?? l10n.requestOtherHelp,
              key: const Key('request-form-about'),
            ),
            if (type.approvers.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.requestTypeConfirmedBy(
                    type.approvers.map((a) => a.name).join(', '),
                  ),
                  key: const Key('request-confirmed-by'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (type.asksDates) ...[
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
            ] else
              const SizedBox(height: 8),
            for (final q in type.fields) _question(l10n, q),
            TextField(
              key: const Key('request-note'),
              controller: _note,
              maxLines: 2,
              maxLength: 500,
              decoration: InputDecoration(labelText: l10n.requestNoteOther),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _error!,
                  key: const Key('request-form-error'),
                  style: TextStyle(color: statusBad),
                ),
              ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('request-send'),
                onPressed: _saving ? null : _send,
                child: Text(l10n.requestSend),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
