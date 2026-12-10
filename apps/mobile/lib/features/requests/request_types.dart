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
import 'form_designer.dart';
import 'my_status_screen.dart' show showRequestForm;

/// The kinds of answer a question of a form can take.
const questionTypes = [
  'TEXT',
  'LONG_TEXT',
  'NUMBER',
  'DATE',
  'TIME',
  'YES_NO',
  'CHOICE',
  'MULTI_CHOICE',
  'PHOTO',
  'FILE',
  'FIRST_NAME',
  'LAST_NAME',
  'FULL_NAME',
  'MEMBER_ID',
  'PHONE',
  'SECTION',
];

/// Filled in by the server from the member's profile; the member types nothing.
bool isAutoQuestion(String type) =>
    type == 'FULL_NAME' || type == 'MEMBER_ID' || type == 'PHONE';

/// Questions a member answers (so they can be made required).
bool questionCanBeRequired(String type) =>
    !isAutoQuestion(type) && type != 'SECTION';

String questionTypeLabel(AppLocalizations l10n, String type) => switch (type) {
  'LONG_TEXT' => l10n.questionTypeLongText,
  'NUMBER' => l10n.questionTypeNumber,
  'DATE' => l10n.questionTypeDate,
  'TIME' => l10n.questionTypeTime,
  'YES_NO' => l10n.questionTypeYesNo,
  'CHOICE' => l10n.questionTypeChoice,
  'MULTI_CHOICE' => l10n.questionTypeMultiChoice,
  'PHOTO' => l10n.questionTypePhoto,
  'FILE' => l10n.questionTypeFile,
  'FIRST_NAME' => l10n.questionTypeFirstName,
  'LAST_NAME' => l10n.questionTypeLastName,
  'FULL_NAME' => l10n.questionTypeFullName,
  'MEMBER_ID' => l10n.questionTypeMemberId,
  'PHONE' => l10n.questionTypePhone,
  'SECTION' => l10n.questionTypeSection,
  _ => l10n.questionTypeText,
};

IconData questionTypeIcon(String type) => switch (type) {
  'LONG_TEXT' => Icons.notes_rounded,
  'NUMBER' => Icons.pin_outlined,
  'DATE' => Icons.event_outlined,
  'TIME' => Icons.schedule_rounded,
  'YES_NO' => Icons.toggle_on_outlined,
  'CHOICE' => Icons.radio_button_checked_rounded,
  'MULTI_CHOICE' => Icons.checklist_rounded,
  'PHOTO' => Icons.add_photo_alternate_outlined,
  'FILE' => Icons.attach_file_rounded,
  'FIRST_NAME' || 'LAST_NAME' => Icons.person_outline_rounded,
  'FULL_NAME' => Icons.badge_outlined,
  'MEMBER_ID' => Icons.alternate_email_rounded,
  'PHONE' => Icons.phone_outlined,
  'SECTION' => Icons.info_outline_rounded,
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
    if (type == 'CHOICE' || type == 'MULTI_CHOICE') 'options': options,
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
    this.fromCommunity = false,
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
    fromCommunity: (j['from_community'] as bool?) ?? false,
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

  /// A copy of a form the community admin made and gave to this group.
  final bool fromCommunity;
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
    Map<String, Object> answers = const {},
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
    Map<String, Object> answers = const {},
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
    return Scaffold(
      appBar: AppBar(title: Text(l10n.requestTypesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        key: const Key('request-type-new'),
        onPressed: () => editRequestType(context, ref, groupId, null),
        icon: const Icon(Icons.add),
        label: Text(l10n.requestTypeNew),
      ),
      body: FormsManageList(groupId: groupId),
    );
  }
}

/// Opens the form editor (a new form when [t] is null), then lists the forms again.
Future<void> editRequestType(
  BuildContext context,
  WidgetRef ref,
  String groupId,
  RequestType? t,
) async {
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => RequestTypeEditor(groupId: groupId, existing: t),
    ),
  );
  ref.invalidate(requestTypesProvider(groupId));
}

/// The forms of a group for its admin. Tapping one offers: edit, open or close it (closed stays
/// visible to members, who are told the admin closed it), delete.
class FormsManageList extends ConsumerWidget {
  const FormsManageList({super.key, required this.groupId, this.header});

  final String groupId;

  /// Shown above the list (the "new form" button of the Forms page).
  final Widget? header;

  Future<void> _actions(
    BuildContext context,
    WidgetRef ref,
    RequestType t,
  ) async {
    final l10n = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(t.name, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            ListTile(
              key: const Key('form-edit'),
              leading: const Icon(Icons.edit_outlined),
              title: Text(l10n.formEdit),
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            ListTile(
              key: const Key('form-toggle'),
              leading: Icon(
                t.active ? Icons.lock_outline : Icons.lock_open_rounded,
              ),
              title: Text(t.active ? l10n.formDisable : l10n.formEnable),
              subtitle: Text(
                t.active ? l10n.formClosedHelp : l10n.formOpenHelp,
              ),
              onTap: () => Navigator.pop(ctx, 'toggle'),
            ),
            ListTile(
              key: const Key('form-delete'),
              leading: Icon(Icons.delete_outline, color: statusBad),
              title: Text(
                l10n.requestTypeDelete,
                style: TextStyle(color: statusBad),
              ),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    final api = ref.read(requestTypesApiProvider);
    try {
      switch (choice) {
        case 'edit':
          await editRequestType(context, ref, groupId, t);
        case 'toggle':
          await api.save(
            groupId,
            typeId: t.id,
            name: t.name,
            makesUnavailable: t.makesUnavailable,
            approvers: [for (final a in t.approvers) a.id],
            active: !t.active,
            description: t.description,
            asksDates: t.asksDates,
            fields: t.fields,
          );
          ref.invalidate(requestTypesProvider(groupId));
        case 'delete':
          final ok = await confirm(
            context,
            title: l10n.requestTypeDeleteTitle(t.name),
            body: l10n.requestTypeDeleteBody,
            confirmLabel: l10n.delete,
            destructive: true,
          );
          if (!ok) return;
          await api.delete(t.id);
          ref.invalidate(requestTypesProvider(groupId));
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final types = ref.watch(requestTypesProvider(groupId));
    return types.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
      data: (list) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          ?header,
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
                onTap: () => _actions(context, ref, t),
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
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (t.fromCommunity)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Pill(
                                label: l10n.formFromCommunity,
                                tone: Tone.violet,
                                icon: Icons.diversity_3_outlined,
                              ),
                            ),
                          Text(
                            [
                              l10n.questionCount(t.fields.length),
                              if (!t.asksDates) l10n.requestTypeNoDays,
                              if (t.asksDates && !t.makesUnavailable)
                                l10n.requestTypeKeepsWorking,
                              if (!t.active) l10n.formClosed,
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
                    const Icon(Icons.more_vert),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The admin makes or changes a form: its name, a text for members, the days or not, its questions,
/// whether it is open, and who confirms it.
class RequestTypeEditor extends ConsumerStatefulWidget {
  const RequestTypeEditor({super.key, required this.groupId, this.existing});

  final String groupId;
  final RequestType? existing;

  @override
  ConsumerState<RequestTypeEditor> createState() => _RequestTypeEditorState();
}

class _RequestTypeEditorState extends ConsumerState<RequestTypeEditor> {
  late final _draft = FormDraft.of(widget.existing);
  late bool _active = widget.existing?.active ?? true;
  late final _approvers = <String>{
    for (final a in widget.existing?.approvers ?? const []) a.id,
  };
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_draft.name.text.trim().isEmpty) {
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
            name: _draft.name.text.trim(),
            makesUnavailable: _draft.takesOffDuty,
            approvers: _approvers.toList(),
            active: _active,
            description: _draft.descriptionOrNull,
            asksDates: _draft.asksDates,
            fields: _draft.fields,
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
        actions: [
          IconButton(
            key: const Key('form-preview'),
            tooltip: l10n.formPreview,
            icon: const Icon(Icons.visibility_outlined),
            onPressed: () => showRequestForm(
              context,
              ref,
              groupId: widget.groupId,
              type: _draft.preview(),
              onDone: () {},
              preview: true,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.existing?.fromCommunity ?? false)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                l10n.formFromCommunityHelp,
                key: const Key('form-from-community'),
                style: text.bodySmall?.copyWith(color: textMuted),
              ),
            ),
          FormDesigner(draft: _draft, nameError: _error),
          if (widget.existing != null)
            SwitchListTile(
              key: const Key('request-type-active'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.formOpen),
              subtitle: Text(_active ? l10n.formOpenHelp : l10n.formClosedHelp),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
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
