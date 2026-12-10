import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../core/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../duties/routine.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../profile/avatar_view.dart';

/// The kinds of answer a question of a form can take.
const questionTypes = [
  'TEXT',
  'LONG_TEXT',
  'NUMBER',
  'DATE',
  'YES_NO',
  'CHOICE',
  'PHOTO',
];

String questionTypeLabel(AppLocalizations l10n, String type) => switch (type) {
  'LONG_TEXT' => l10n.questionTypeLongText,
  'NUMBER' => l10n.questionTypeNumber,
  'DATE' => l10n.questionTypeDate,
  'YES_NO' => l10n.questionTypeYesNo,
  'CHOICE' => l10n.questionTypeChoice,
  'PHOTO' => l10n.questionTypePhoto,
  _ => l10n.questionTypeText,
};

IconData questionTypeIcon(String type) => switch (type) {
  'LONG_TEXT' => Icons.notes_rounded,
  'NUMBER' => Icons.pin_outlined,
  'DATE' => Icons.event_outlined,
  'YES_NO' => Icons.toggle_on_outlined,
  'CHOICE' => Icons.radio_button_checked_rounded,
  'PHOTO' => Icons.photo_camera_outlined,
  _ => Icons.short_text_rounded,
};

/// One question of a form, as the admin wrote it.
class FormQuestion {
  const FormQuestion({
    required this.id,
    required this.label,
    required this.type,
    this.required = false,
    this.options = const [],
  });

  factory FormQuestion.fromJson(Map<String, dynamic> j) => FormQuestion(
    id: j['id'] as String,
    label: j['label'] as String,
    type: j['type'] as String,
    required: (j['required'] as bool?) ?? false,
    options: ((j['options'] as List?) ?? const []).cast<String>(),
  );

  final String id;
  final String label;

  /// One of [questionTypes].
  final String type;
  final bool required;

  /// The choices of a CHOICE question.
  final List<String> options;

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'type': type,
    'required': required,
    if (type == 'CHOICE') 'options': options,
  };
}

/// A form the group admin made for members to ask for something (sick leave, a permission,
/// equipment…): a text for members, the days or not, questions, and the people chosen to confirm
/// it. With nobody chosen, the leaders who handle requests confirm it.
class RequestType {
  const RequestType({
    required this.id,
    required this.name,
    required this.kind,
    required this.makesUnavailable,
    required this.active,
    this.approvers = const [],
    this.description,
    this.asksDates = true,
    this.fields = const [],
  });

  factory RequestType.fromJson(Map<String, dynamic> j) => RequestType(
    id: j['id'] as String,
    name: j['name'] as String,
    kind: j['kind'] as String,
    makesUnavailable: (j['makes_unavailable'] as bool?) ?? true,
    active: (j['active'] as bool?) ?? true,
    approvers: ((j['approvers'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((a) => (id: a['id'] as String, name: a['name'] as String))
        .toList(),
    description: j['description'] as String?,
    asksDates: (j['asks_dates'] as bool?) ?? true,
    fields: ((j['fields'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(FormQuestion.fromJson)
        .toList(),
  );

  final String id;
  final String name;

  /// OTHER for every form the admin makes (SICK and BREAK only in old history).
  final String kind;
  final bool makesUnavailable;
  final bool active;
  final List<({String id, String name})> approvers;

  /// What members should know before they fill it in.
  final String? description;

  /// Whether the form asks for the days (from – to); only then can it take somebody off duty.
  final bool asksDates;
  final List<FormQuestion> fields;
}

abstract class RequestTypesApi {
  Future<List<RequestType>> types(String groupId);
  Future<void> save(
    String groupId, {
    String? typeId,
    required String name,
    required bool makesUnavailable,
    required List<String> approvers,
    bool active = true,
    String? description,
    bool asksDates = true,
    List<FormQuestion> fields = const [],
  });

  /// The admin deletes a form; requests sent with it keep their history.
  Future<void> delete(String typeId);

  /// Sends a request with a form ([answers]: question id → answer); returns its id.
  Future<String> send(
    String typeId, {
    DateTime? from,
    DateTime? to,
    String? note,
    Map<String, String> answers = const {},
  });
}

class SupabaseRequestTypesApi implements RequestTypesApi {
  SupabaseRequestTypesApi(this._ref);

  final Ref _ref;

  @override
  Future<List<RequestType>> types(String groupId) async =>
      ((await _ref
                  .read(supabaseClientProvider)
                  .rpc('list_request_types', params: {'p_group': groupId}))
              as List)
          .cast<Map<String, dynamic>>()
          .map(RequestType.fromJson)
          .toList();

  @override
  Future<void> save(
    String groupId, {
    String? typeId,
    required String name,
    required bool makesUnavailable,
    required List<String> approvers,
    bool active = true,
    String? description,
    bool asksDates = true,
    List<FormQuestion> fields = const [],
  }) async {
    await _ref
        .read(supabaseClientProvider)
        .rpc(
          'save_request_type',
          params: {
            'p_group': groupId,
            'p_type': typeId,
            'p_name': name,
            'p_makes_unavailable': makesUnavailable,
            'p_approvers': approvers,
            'p_active': active,
            'p_description': description,
            'p_asks_dates': asksDates,
            'p_fields': [for (final f in fields) f.toJson()],
          },
        );
  }

  @override
  Future<void> delete(String typeId) async {
    await _ref
        .read(supabaseClientProvider)
        .rpc('delete_request_type', params: {'p_type': typeId});
  }

  @override
  Future<String> send(
    String typeId, {
    DateTime? from,
    DateTime? to,
    String? note,
    Map<String, String> answers = const {},
  }) async =>
      await _ref
              .read(supabaseClientProvider)
              .rpc(
                'create_typed_request',
                params: {
                  'p_type': typeId,
                  'p_starts_on': from == null ? null : isoDay(from),
                  'p_ends_on': to == null ? null : isoDay(to),
                  'p_note': note,
                  'p_answers': answers,
                },
              )
          as String;
}

final requestTypesApiProvider = Provider<RequestTypesApi>(
  (ref) => SupabaseRequestTypesApi(ref),
);

final requestTypesProvider = FutureProvider.autoDispose
    .family<List<RequestType>, String>(
      (ref, groupId) => ref.watch(requestTypesApiProvider).types(groupId),
    );

/// The request forms of a group, for its admin: what members can ask for and who confirms each.
class RequestTypesScreen extends ConsumerWidget {
  const RequestTypesScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final types = ref.watch(requestTypesProvider(groupId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.requestTypesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        key: const Key('request-type-new'),
        onPressed: () => _edit(context, ref, null),
        icon: const Icon(Icons.add),
        label: Text(l10n.requestTypeNew),
      ),
      body: types.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            Text(l10n.requestTypesHelp),
            const SizedBox(height: 12),
            if (list.isEmpty)
              Text(
                l10n.requestTypesNone,
                key: const Key('request-types-none'),
                style: TextStyle(color: textMuted),
              ),
            for (final t in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SurfaceCard(
                  key: ValueKey('request-type-${t.name}'),
                  padding: const EdgeInsets.all(12),
                  onTap: () => _edit(context, ref, t),
                  child: Row(
                    children: [
                      IconTile(
                        Icons.assignment_outlined,
                        tone: t.active ? Tone.sky : Tone.neutral,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              [
                                l10n.questionCount(t.fields.length),
                                if (!t.asksDates) l10n.requestTypeNoDays,
                                if (t.asksDates && !t.makesUnavailable)
                                  l10n.requestTypeKeepsWorking,
                                if (!t.active) l10n.requestTypeNotUsed,
                              ].join(' · '),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              t.approvers.isEmpty
                                  ? l10n.requestTypeHandlersConfirm
                                  : l10n.requestTypeConfirmedBy(
                                      t.approvers.map((a) => a.name).join(', '),
                                    ),
                              style: Theme.of(
                                context,
                              ).textTheme.bodySmall?.copyWith(color: textMuted),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    RequestType? t,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RequestTypeEditor(groupId: groupId, existing: t),
      ),
    );
    ref.invalidate(requestTypesProvider(groupId));
  }
}

/// The admin makes or changes a form: its name, a text for members, the days or not, its questions
/// and who confirms it.
class RequestTypeEditor extends ConsumerStatefulWidget {
  const RequestTypeEditor({super.key, required this.groupId, this.existing});

  final String groupId;
  final RequestType? existing;

  @override
  ConsumerState<RequestTypeEditor> createState() => _RequestTypeEditorState();
}

class _RequestTypeEditorState extends ConsumerState<RequestTypeEditor> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _about = TextEditingController(text: widget.existing?.description);
  late bool _days = widget.existing?.asksDates ?? true;
  late bool _blocks = widget.existing?.makesUnavailable ?? true;
  late bool _active = widget.existing?.active ?? true;
  late final _questions = [...?widget.existing?.fields];
  late final _approvers = <String>{
    for (final a in widget.existing?.approvers ?? const []) a.id,
  };
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _about.dispose();
    super.dispose();
  }

  Future<void> _editQuestion(int? index) async {
    final q = await showQuestionEditor(
      context,
      existing: index == null ? null : _questions[index],
      takenIds: {for (final q in _questions) q.id},
    );
    if (q == null || !mounted) return;
    setState(() {
      if (index == null) {
        _questions.add(q);
      } else {
        _questions[index] = q;
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = l10n.requestTypeNameRequired);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await ref
          .read(requestTypesApiProvider)
          .save(
            widget.groupId,
            typeId: widget.existing?.id,
            name: _name.text.trim(),
            makesUnavailable: _days && _blocks,
            approvers: _approvers.toList(),
            active: _active,
            description: _about.text.trim().isEmpty ? null : _about.text.trim(),
            asksDates: _days,
            fields: _questions,
          );
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e);
      }
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.requestTypeDeleteTitle(widget.existing!.name),
      body: l10n.requestTypeDeleteBody,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(requestTypesApiProvider).delete(widget.existing!.id);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final members =
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? l10n.requestTypeNew : widget.existing!.name,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('request-type-name'),
            controller: _name,
            maxLength: 40,
            decoration: InputDecoration(
              labelText: l10n.requestTypeName,
              hintText: l10n.requestTypeNameHint,
              errorText: _error,
            ),
          ),
          TextField(
            key: const Key('request-type-description'),
            controller: _about,
            maxLength: 300,
            minLines: 1,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: l10n.requestTypeDescription,
              hintText: l10n.requestTypeDescriptionHint,
            ),
          ),
          SwitchListTile(
            key: const Key('request-type-days'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.requestTypeAsksDates),
            subtitle: Text(l10n.requestTypeAsksDatesHelp),
            value: _days,
            onChanged: (v) => setState(() => _days = v),
          ),
          if (_days)
            SwitchListTile(
              key: const Key('request-type-blocks'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.requestTypeBlocks),
              subtitle: Text(l10n.requestTypeBlocksHelp),
              value: _blocks,
              onChanged: (v) => setState(() => _blocks = v),
            ),
          if (widget.existing != null)
            SwitchListTile(
              key: const Key('request-type-active'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.requestTypeActive),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
          const Divider(height: 24),
          Text(l10n.requestTypeQuestions, style: text.titleMedium),
          Text(l10n.requestTypeQuestionsHelp, style: text.bodySmall),
          const SizedBox(height: 8),
          if (_questions.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.requestTypeNoQuestions,
                key: const Key('no-questions'),
                style: TextStyle(color: textMuted),
              ),
            ),
          for (final (i, q) in _questions.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SurfaceCard(
                key: Key('question-$i'),
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                onTap: () => _editQuestion(i),
                child: Row(
                  children: [
                    IconTile(questionTypeIcon(q.type), size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            q.required ? '${q.label} *' : q.label,
                            style: text.bodyLarge,
                          ),
                          Text(
                            [
                              questionTypeLabel(l10n, q.type),
                              if (q.type == 'CHOICE') q.options.join(', '),
                            ].join(' · '),
                            style: text.bodySmall?.copyWith(color: textMuted),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (i > 0)
                      IconButton(
                        key: Key('question-up-$i'),
                        tooltip: l10n.questionMoveUp,
                        onPressed: () => setState(
                          () =>
                              _questions.insert(i - 1, _questions.removeAt(i)),
                        ),
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                    IconButton(
                      key: Key('question-delete-$i'),
                      tooltip: l10n.questionDelete,
                      onPressed: () => setState(() => _questions.removeAt(i)),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
            ),
          if (_questions.length < 20)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                key: const Key('question-add'),
                onPressed: () => _editQuestion(null),
                icon: const Icon(Icons.add),
                label: Text(l10n.questionAdd),
              ),
            ),
          const Divider(height: 32),
          Text(l10n.requestTypeWhoConfirms, style: text.titleMedium),
          Text(l10n.requestTypeWhoConfirmsHelp, style: text.bodySmall),
          for (final m in members)
            CheckboxListTile(
              key: Key('approver-${m.displayName}'),
              contentPadding: EdgeInsets.zero,
              secondary: AvatarView(
                name: m.displayName,
                photoPath: m.photoPath,
                radius: 18,
              ),
              title: Text(m.displayName),
              subtitle: m.rankTitle == null ? null : Text(m.rankTitle!),
              value: _approvers.contains(m.userId),
              onChanged: (on) => setState(() {
                if (on == true) {
                  _approvers.add(m.userId);
                } else {
                  _approvers.remove(m.userId);
                }
              }),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('request-type-save'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(l10n.settingsSave),
            ),
          ),
          if (widget.existing != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                key: const Key('request-type-delete'),
                style: TextButton.styleFrom(foregroundColor: statusBad),
                onPressed: _saving ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.requestTypeDelete),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Writes or changes one question: the question, the kind of answer, whether it must be answered,
/// and the choices of a list. Returns null when left without saving.
Future<FormQuestion?> showQuestionEditor(
  BuildContext context, {
  FormQuestion? existing,
  Set<String> takenIds = const {},
}) => showModalBottomSheet<FormQuestion>(
  context: context,
  isScrollControlled: true,
  builder: (ctx) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
    child: _QuestionEditor(existing: existing, takenIds: takenIds),
  ),
);

class _QuestionEditor extends StatefulWidget {
  const _QuestionEditor({this.existing, required this.takenIds});

  final FormQuestion? existing;
  final Set<String> takenIds;

  @override
  State<_QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<_QuestionEditor> {
  late final _label = TextEditingController(text: widget.existing?.label);
  late final _options = TextEditingController(
    text: widget.existing?.options.join('\n'),
  );
  late String _type = widget.existing?.type ?? 'TEXT';
  late bool _required = widget.existing?.required ?? false;
  String? _labelError;
  String? _optionsError;

  @override
  void dispose() {
    _label.dispose();
    _options.dispose();
    super.dispose();
  }

  String _newId() {
    var n = DateTime.now().microsecondsSinceEpoch;
    while (widget.takenIds.contains('q${n.toRadixString(36)}')) {
      n++;
    }
    return 'q${n.toRadixString(36)}';
  }

  void _done() {
    final l10n = AppLocalizations.of(context);
    final label = _label.text.trim();
    final options = <String>{
      for (final o in _options.text.split('\n'))
        if (o.trim().isNotEmpty) o.trim(),
    }.toList();
    setState(() {
      _labelError = label.isEmpty ? l10n.questionLabelRequired : null;
      _optionsError = _type == 'CHOICE' && options.length < 2
          ? l10n.questionOptionsTooFew
          : null;
    });
    if (_labelError != null || _optionsError != null) return;
    Navigator.of(context).pop(
      FormQuestion(
        id: widget.existing?.id ?? _newId(),
        label: label,
        type: _type,
        required: _required,
        options: _type == 'CHOICE' ? options.take(20).toList() : const [],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing == null ? l10n.questionNew : l10n.questionEdit,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('question-label'),
              controller: _label,
              autofocus: widget.existing == null,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: l10n.questionLabel,
                hintText: l10n.questionLabelHint,
                errorText: _labelError,
              ),
            ),
            Text(
              l10n.questionTypeTitle,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final t in questionTypes)
                  ChoiceChip(
                    key: Key('question-type-$t'),
                    avatar: Icon(questionTypeIcon(t), size: 18),
                    label: Text(questionTypeLabel(l10n, t)),
                    selected: _type == t,
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
            if (_type == 'CHOICE') ...[
              const SizedBox(height: 12),
              TextField(
                key: const Key('question-options'),
                controller: _options,
                minLines: 3,
                maxLines: 8,
                decoration: InputDecoration(
                  labelText: l10n.questionOptions,
                  errorText: _optionsError,
                ),
              ),
            ],
            SwitchListTile(
              key: const Key('question-required'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.questionRequired),
              value: _required,
              onChanged: (v) => setState(() => _required = v),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('question-done'),
                onPressed: _done,
                child: Text(l10n.questionDone),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
