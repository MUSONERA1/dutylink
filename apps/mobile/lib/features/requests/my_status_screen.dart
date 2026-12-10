import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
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
import 'request_detail_screen.dart';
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
      'FILE' => attachmentName(a.value),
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
    final api = ref.read(requestsApiProvider);
    final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());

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
            FormCards(groupId: groupId, onDone: () => _refresh(ref)),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                l10n.statusHistory,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            MyRequestsList(groupId: groupId, onChanged: () => _refresh(ref)),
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

  /// The admin looks at the form as members will see it; nothing can be sent.
  bool preview = false,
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
      preview: preview,
    ),
  ),
);

class _RequestForm extends ConsumerStatefulWidget {
  const _RequestForm({
    required this.groupId,
    required this.type,
    required this.onDone,
    this.today,
    this.preview = false,
  });

  final String groupId;
  final RequestType type;
  final VoidCallback onDone;
  final DateTime? today;
  final bool preview;

  @override
  ConsumerState<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends ConsumerState<_RequestForm> {
  final _note = TextEditingController();
  late DateTime _from = _today();
  late DateTime _to = _today().add(const Duration(days: 2));

  /// Typed answers (short answer, paragraph, number, first and last name), by question id. The
  /// names start filled in from my profile; I may correct them.
  late final _typed = {
    for (final q in widget.type.fields)
      if (const [
        'TEXT',
        'LONG_TEXT',
        'NUMBER',
        'FIRST_NAME',
        'LAST_NAME',
      ].contains(q.type))
        q.id: TextEditingController(text: _nameFor(q.type)),
  };

  /// Attached files, by question id.
  final _files = <String, ({Uint8List bytes, String name})>{};

  String? _nameFor(String type) {
    final name = ref.read(profileProvider).valueOrNull?.displayName.trim();
    if (name == null || name.isEmpty) return null;
    final parts = name.split(RegExp(r'\s+'));
    return switch (type) {
      'FIRST_NAME' => parts.first,
      'LAST_NAME' => parts.length > 1 ? parts.sublist(1).join(' ') : null,
      _ => null,
    };
  }

  Future<void> _pickFile(FormQuestion q) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'doc',
        'docx',
        'xls',
        'xlsx',
        'txt',
        'jpg',
        'jpeg',
        'png',
      ],
    );
    final f = picked.firstOrNull;
    if (f == null) return;
    final bytes = await f.xFile.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) {
      if (mounted) {
        setState(() => _error = AppLocalizations.of(context).formFileTooBig);
      }
      return;
    }
    if (mounted) setState(() => _files[q.id] = (bytes: bytes, name: f.name));
  }

  /// Chosen answers (date, time, yes/no, one of a list), by question id.
  final _chosen = <String, String>{};

  /// Several of a list, by question id.
  final _multi = <String, Set<String>>{};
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
    if (!questionCanBeRequired(q.type)) return true;
    if (q.type == 'PHOTO') return _photos.containsKey(q.id);
    if (q.type == 'FILE') return _files.containsKey(q.id);
    if (q.type == 'MULTI_CHOICE') return _multi[q.id]?.isNotEmpty ?? false;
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
      final answers = <String, Object>{
        for (final e in _typed.entries)
          if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim(),
        ..._chosen,
        for (final e in _multi.entries)
          if (e.value.isNotEmpty) e.key: e.value.toList(),
      };
      if (_photos.isNotEmpty || _files.isNotEmpty) {
        final me = ref.read(profileProvider).valueOrNull;
        if (me != null) {
          for (final e in _photos.entries) {
            answers[e.key] = await api.uploadMedical(
              widget.groupId,
              me.id,
              e.value,
            );
          }
          for (final e in _files.entries) {
            answers[e.key] = await api.uploadAttachment(
              widget.groupId,
              me.id,
              e.value.bytes,
              e.value.name,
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

  Future<void> _pickTime(FormQuestion q) async {
    final now = TimeOfDay.now();
    final t = await showTimePicker(context: context, initialTime: now);
    if (t == null) return;
    setState(
      () => _chosen[q.id] =
          '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
    );
  }

  Widget _labelled(String label, Widget child) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 4),
        child,
      ],
    ),
  );

  Widget _question(AppLocalizations l10n, FormQuestion q) {
    final text = Theme.of(context).textTheme;
    final label = q.required ? '${q.label} *' : q.label;
    final key = Key('answer-${q.id}');
    final me = ref.watch(profileProvider).valueOrNull;
    switch (q.type) {
      case 'SECTION':
        // Words from the admin, nothing to answer.
        return Container(
          key: key,
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: surfaceSoft,
            borderRadius: BorderRadius.circular(Radii.m),
          ),
          child: Text(q.label),
        );
      case 'FULL_NAME' || 'MEMBER_ID' || 'PHONE':
        final value = switch (q.type) {
          'FULL_NAME' => me?.displayName,
          'PHONE' => me?.phoneE164,
          _ => me?.username == null ? me?.phoneE164 : '@${me!.username}',
        };
        return ListTile(
          key: key,
          contentPadding: EdgeInsets.zero,
          leading: Icon(questionTypeIcon(q.type)),
          title: Text(q.label),
          subtitle: Text(value ?? '…'),
          trailing: Tooltip(
            message: l10n.questionAutoHelp,
            child: Icon(Icons.lock_outline, size: 18, color: textMuted),
          ),
        );
      case 'FILE':
        final chosen = _files[q.id];
        return _labelled(
          label,
          OutlinedButton.icon(
            key: key,
            onPressed: () => _pickFile(q),
            icon: Icon(
              chosen != null
                  ? Icons.check_circle_outline
                  : Icons.attach_file_rounded,
            ),
            label: Text(
              chosen?.name ?? l10n.formChooseFile,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      case 'TEXT' || 'LONG_TEXT' || 'NUMBER' || 'FIRST_NAME' || 'LAST_NAME':
        return TextField(
          key: key,
          controller: _typed[q.id],
          maxLength: switch (q.type) {
            'LONG_TEXT' => 2000,
            'NUMBER' => 15,
            'FIRST_NAME' || 'LAST_NAME' => 100,
            _ => 200,
          },
          minLines: q.type == 'LONG_TEXT' ? 3 : 1,
          maxLines: q.type == 'LONG_TEXT' ? 8 : 1,
          keyboardType: q.type == 'NUMBER'
              ? const TextInputType.numberWithOptions(decimal: true)
              : null,
          decoration: InputDecoration(labelText: label),
        );
      case 'DATE' || 'TIME':
        final v = _chosen[q.id];
        final date = q.type == 'DATE';
        return ListTile(
          key: key,
          contentPadding: EdgeInsets.zero,
          leading: Icon(questionTypeIcon(q.type)),
          title: Text(label),
          subtitle: Text(
            v == null
                ? (date ? l10n.formChooseDate : l10n.formChooseTime)
                : date
                ? answerText(
                    context,
                    l10n,
                    FormAnswer(label: '', type: 'DATE', value: v),
                  )
                : v,
          ),
          onTap: () => date ? _pickDate(q) : _pickTime(q),
        );
      case 'PHOTO':
        return _labelled(
          label,
          OutlinedButton.icon(
            key: key,
            onPressed: () => _pickPhoto(q),
            icon: Icon(
              _photos.containsKey(q.id)
                  ? Icons.check_circle_outline
                  : Icons.add_photo_alternate_outlined,
            ),
            label: Text(
              _photos.containsKey(q.id)
                  ? l10n.formPhotoChosen
                  : l10n.formChoosePhoto,
            ),
          ),
        );
      case 'MULTI_CHOICE':
        final picked = _multi[q.id] ?? <String>{};
        return _labelled(
          label,
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final o in q.options)
                FilterChip(
                  key: Key('answer-${q.id}-$o'),
                  label: Text(o),
                  selected: picked.contains(o),
                  onSelected: (on) => setState(() {
                    // The latest choices, not the ones of the last drawing.
                    final next = {...?_multi[q.id]};
                    on ? next.add(o) : next.remove(o);
                    _multi[q.id] = next;
                  }),
                ),
            ],
          ),
        );
      default:
        // Yes or no, or one of a list: chips to tap.
        final options = q.type == 'YES_NO'
            ? [('true', l10n.formYes), ('false', l10n.formNo)]
            : [for (final o in q.options) (o, o)];
        return _labelled(
          label,
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (value, shown) in options)
                ChoiceChip(
                  key: Key('answer-${q.id}-$value'),
                  label: Text(shown, style: text.bodyMedium),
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
                onPressed: _saving || widget.preview ? null : _send,
                child: Text(
                  widget.preview ? l10n.formPreviewNoSend : l10n.requestSend,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The group's forms to fill in, one card each. A form the admin closed stays listed, greyed with
/// a lock; tapping it says the admin closed it.
class FormCards extends ConsumerWidget {
  const FormCards({super.key, required this.groupId, required this.onDone});

  final String groupId;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final types = ref.watch(requestTypesProvider(groupId)).valueOrNull;
    if (types == null) return const SizedBox.shrink();
    if (types.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          l10n.statusNoKinds,
          key: const Key('no-kinds'),
          style: TextStyle(color: textMuted),
        ),
      );
    }
    return Column(
      children: [
        for (final t in types)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SurfaceCard(
              key: Key('request-kind-${t.name}'),
              padding: const EdgeInsets.all(12),
              color: t.active ? null : surfaceSoft,
              onTap: () => openGroupForm(
                context,
                ref,
                groupId: groupId,
                type: t,
                onDone: onDone,
              ),
              child: Row(
                children: [
                  IconTile(
                    t.active ? Icons.assignment_outlined : Icons.lock_outline,
                    tone: t.active ? Tone.sky : Tone.neutral,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.name,
                          style: text.titleMedium?.copyWith(
                            color: t.active ? null : textMuted,
                          ),
                        ),
                        if (!t.active)
                          Text(
                            l10n.formClosed,
                            style: text.bodySmall?.copyWith(color: statusBad),
                          )
                        else if (t.description != null)
                          Text(
                            t.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall?.copyWith(color: textMuted),
                          ),
                      ],
                    ),
                  ),
                  Icon(t.active ? Icons.chevron_right : Icons.lock_outline),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// My requests in a group, newest first: where each stands and how much feedback came; a waiting
/// one can be cancelled; tapping one opens it with its answers and feedback.
class MyRequestsList extends ConsumerWidget {
  const MyRequestsList({super.key, required this.groupId, this.onChanged});

  final String groupId;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final history = ref.watch(myRequestsProvider(groupId));
    return history.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(groupErrorMessage(l10n, e)),
      ),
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
                        requestStatusOf(l10n, r).$1,
                        if (r.decisionComment != null) r.decisionComment!,
                        if (r.feedback.isNotEmpty)
                          l10n.formFeedbackCount(r.feedback.length),
                      ].join(' · '),
                    ),
                    trailing: r.pending
                        ? TextButton(
                            key: Key('cancel-${r.id}'),
                            onPressed: () async {
                              try {
                                await ref
                                    .read(requestsApiProvider)
                                    .cancel(r.id);
                                ref.invalidate(myRequestsProvider(groupId));
                                onChanged?.call();
                              } catch (e) {
                                if (context.mounted) showError(context, e);
                              }
                            },
                            child: Text(l10n.cancel),
                          )
                        : const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            RequestDetailScreen(groupId: groupId, request: r),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Opens a form to fill in; a form the admin closed says so instead.
Future<void> openGroupForm(
  BuildContext context,
  WidgetRef ref, {
  required String groupId,
  required RequestType type,
  VoidCallback? onDone,
}) async {
  final l10n = AppLocalizations.of(context);
  if (!type.active) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('form-closed'),
        icon: const Icon(Icons.lock_outline),
        title: Text(l10n.formClosedTitle),
        content: Text(l10n.formClosedBody(type.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.formOk),
          ),
        ],
      ),
    );
    return;
  }
  await showRequestForm(
    context,
    ref,
    groupId: groupId,
    type: type,
    onDone:
        onDone ??
        () {
          ref.invalidate(myRequestsProvider(groupId));
          ref.invalidate(myStatusProvider(groupId));
        },
  );
}
