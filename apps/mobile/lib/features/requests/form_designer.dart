import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import 'request_types.dart';

/// The most questions a form can have (the server checks the same).
const maxQuestions = 30;

/// The parts of the general form template, in their order: the maker ticks the ones the form
/// needs (a sick form: title, first name, last name, date, message, a file…) and can add others.
List<(String, String, String, bool)> standardParts(AppLocalizations l10n) => [
  ('title', 'TEXT', l10n.partTitle, true),
  ('first_name', 'FIRST_NAME', l10n.questionTypeFirstName, true),
  ('last_name', 'LAST_NAME', l10n.questionTypeLastName, true),
  ('full_name', 'FULL_NAME', l10n.partFullName, false),
  ('user_id', 'MEMBER_ID', l10n.partUserId, false),
  ('phone', 'PHONE', l10n.partPhone, false),
  ('date', 'DATE', l10n.questionTypeDate, false),
  ('time', 'TIME', l10n.questionTypeTime, false),
  ('body', 'LONG_TEXT', l10n.partMessage, true),
  ('image', 'PHOTO', l10n.partImage, false),
  ('file', 'FILE', l10n.partFile, false),
];

/// A form being made: its name, a text for members, the days or not, whether it takes the person off
/// duty, and its questions. Shared by the group admin's editor and the community's.
class FormDraft extends ChangeNotifier {
  FormDraft({
    String name = '',
    String? description,
    this.asksDates = true,
    this.blocks = true,
    List<FormQuestion> fields = const [],
  }) : name = TextEditingController(text: name),
       description = TextEditingController(text: description),
       fields = [...fields];

  factory FormDraft.of(RequestType? t) => FormDraft(
    name: t?.name ?? '',
    description: t?.description,
    asksDates: t?.asksDates ?? true,
    blocks: t?.makesUnavailable ?? true,
    fields: t?.fields ?? const [],
  );

  final TextEditingController name;
  final TextEditingController description;
  bool asksDates;
  bool blocks;
  final List<FormQuestion> fields;

  String? get descriptionOrNull =>
      description.text.trim().isEmpty ? null : description.text.trim();

  /// Only a form that asks for days can take somebody off duty.
  bool get takesOffDuty => asksDates && blocks;

  void change(VoidCallback f) {
    f();
    notifyListeners();
  }

  /// The form as members will see it (for the preview).
  RequestType preview() => RequestType(
    id: 'preview',
    name: name.text.trim().isEmpty ? '…' : name.text.trim(),
    kind: 'OTHER',
    makesUnavailable: takesOffDuty,
    active: true,
    description: descriptionOrNull,
    asksDates: asksDates,
    fields: fields,
  );

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }
}

/// Name, text for members, days, off duty and the questions of a [FormDraft], to put in a list.
class FormDesigner extends StatelessWidget {
  const FormDesigner({super.key, required this.draft, this.nameError});

  final FormDraft draft;
  final String? nameError;

  Future<void> _edit(BuildContext context, int? index) async {
    final q = await showQuestionEditor(
      context,
      existing: index == null ? null : draft.fields[index],
      takenIds: {for (final q in draft.fields) q.id},
    );
    if (q == null) return;
    draft.change(() {
      if (index == null) {
        draft.fields.add(q);
      } else {
        draft.fields[index] = q;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('request-type-name'),
            controller: draft.name,
            maxLength: 40,
            decoration: InputDecoration(
              labelText: l10n.requestTypeName,
              hintText: l10n.requestTypeNameHint,
              errorText: nameError,
            ),
          ),
          TextField(
            key: const Key('request-type-description'),
            controller: draft.description,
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
            value: draft.asksDates,
            onChanged: (v) => draft.change(() => draft.asksDates = v),
          ),
          if (draft.asksDates)
            SwitchListTile(
              key: const Key('request-type-blocks'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.requestTypeBlocks),
              subtitle: Text(l10n.requestTypeBlocksHelp),
              value: draft.blocks,
              onChanged: (v) => draft.change(() => draft.blocks = v),
            ),
          const Divider(height: 24),
          Text(l10n.formParts, style: text.titleMedium),
          Text(l10n.formPartsHelp, style: text.bodySmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (id, type, label, required) in standardParts(l10n))
                FilterChip(
                  key: Key('part-$id'),
                  avatar: Icon(questionTypeIcon(type), size: 18),
                  label: Text(label),
                  selected: draft.fields.any((f) => f.id == id),
                  onSelected: (on) => draft.change(() {
                    if (!on) {
                      draft.fields.removeWhere((f) => f.id == id);
                      return;
                    }
                    if (draft.fields.length >= maxQuestions) return;
                    // In the order of the template, before the questions added by hand.
                    final order = [for (final p in standardParts(l10n)) p.$1];
                    final mine = order.indexOf(id);
                    var at = draft.fields.indexWhere((f) {
                      final i = order.indexOf(f.id);
                      return i < 0 || i > mine;
                    });
                    if (at < 0) at = draft.fields.length;
                    draft.fields.insert(
                      at,
                      FormQuestion(
                        id: id,
                        label: label,
                        type: type,
                        required: required && questionCanBeRequired(type),
                      ),
                    );
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(l10n.requestTypeQuestions, style: text.titleMedium),
          Text(l10n.requestTypeQuestionsHelp, style: text.bodySmall),
          const SizedBox(height: 8),
          if (draft.fields.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.requestTypeNoQuestions,
                key: const Key('no-questions'),
                style: TextStyle(color: textMuted),
              ),
            ),
          for (final (i, q) in draft.fields.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SurfaceCard(
                key: Key('question-$i'),
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                onTap: () => _edit(context, i),
                child: Row(
                  children: [
                    IconTile(
                      questionTypeIcon(q.type),
                      size: 34,
                      tone: isAutoQuestion(q.type) ? Tone.leaf : Tone.brand,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            q.required ? '${q.label} *' : q.label,
                            style: text.bodyLarge,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            [
                              questionTypeLabel(l10n, q.type),
                              if (q.options.isNotEmpty) q.options.join(', '),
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
                        onPressed: () => draft.change(
                          () => draft.fields.insert(
                            i - 1,
                            draft.fields.removeAt(i),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                    IconButton(
                      key: Key('question-delete-$i'),
                      tooltip: l10n.questionDelete,
                      onPressed: () =>
                          draft.change(() => draft.fields.removeAt(i)),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
            ),
          if (draft.fields.length < maxQuestions)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                key: const Key('question-add'),
                onPressed: () => _edit(context, null),
                icon: const Icon(Icons.add),
                label: Text(l10n.questionAdd),
              ),
            ),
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

  bool get _hasOptions => _type == 'CHOICE' || _type == 'MULTI_CHOICE';
  bool get _section => _type == 'SECTION';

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
      _optionsError = _hasOptions && options.length < 2
          ? l10n.questionOptionsTooFew
          : null;
    });
    if (_labelError != null || _optionsError != null) return;
    Navigator.of(context).pop(
      FormQuestion(
        id: widget.existing?.id ?? _newId(),
        label: label,
        type: _type,
        required: _required && questionCanBeRequired(_type),
        options: _hasOptions ? options.take(20).toList() : const [],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing == null ? l10n.questionNew : l10n.questionEdit,
              style: text.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('question-label'),
              controller: _label,
              autofocus: widget.existing == null,
              maxLength: _section ? 300 : 80,
              minLines: 1,
              maxLines: _section ? 5 : 2,
              decoration: InputDecoration(
                labelText: _section
                    ? l10n.questionSectionLabel
                    : l10n.questionLabel,
                hintText: _section ? null : l10n.questionLabelHint,
                errorText: _labelError,
              ),
            ),
            Text(l10n.questionTypeTitle, style: text.titleSmall),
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
            if (isAutoQuestion(_type))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.questionAutoHelp,
                  key: const Key('question-auto-help'),
                  style: text.bodySmall?.copyWith(color: textMuted),
                ),
              ),
            if (_hasOptions) ...[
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
            if (questionCanBeRequired(_type))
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
