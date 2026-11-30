import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../duties/routine.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../profile/avatar_view.dart';

/// A kind of request members can send (Sick, Break, or one the admin made, like Training), with
/// the people chosen to confirm it. With nobody chosen, the leaders who handle requests confirm it.
class RequestType {
  const RequestType({
    required this.id,
    required this.name,
    required this.kind,
    required this.makesUnavailable,
    required this.active,
    this.approvers = const [],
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
  );

  final String id;
  final String name;

  /// SICK, BREAK or OTHER (a kind the admin made).
  final String kind;
  final bool makesUnavailable;
  final bool active;
  final List<({String id, String name})> approvers;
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
  });

  /// Sends a request of a kind; returns its id.
  Future<String> send(
    String typeId, {
    required DateTime from,
    required DateTime to,
    String? note,
    String? medicalPath,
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
          },
        );
  }

  @override
  Future<String> send(
    String typeId, {
    required DateTime from,
    required DateTime to,
    String? note,
    String? medicalPath,
  }) async =>
      await _ref
              .read(supabaseClientProvider)
              .rpc(
                'create_typed_request',
                params: {
                  'p_type': typeId,
                  'p_starts_on': isoDay(from),
                  'p_ends_on': isoDay(to),
                  'p_note': note,
                  'p_medical_path': medicalPath,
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

/// The kinds of request of a group, for its admin: what members can ask for and who confirms each.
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
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.requestTypesHelp),
            ),
            for (final t in list)
              ListTile(
                key: ValueKey('request-type-${t.name}'),
                leading: Icon(
                  t.kind == 'SICK'
                      ? Icons.sick_outlined
                      : t.kind == 'BREAK'
                      ? Icons.beach_access_outlined
                      : Icons.event_busy_outlined,
                  color: t.active ? navy : borderSoft,
                ),
                title: Text(t.name),
                subtitle: Text(
                  [
                    t.approvers.isEmpty
                        ? l10n.requestTypeHandlersConfirm
                        : l10n.requestTypeConfirmedBy(
                            t.approvers.map((a) => a.name).join(', '),
                          ),
                    if (!t.makesUnavailable) l10n.requestTypeKeepsWorking,
                    if (!t.active) l10n.requestTypeNotUsed,
                  ].join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _edit(context, ref, t),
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

class RequestTypeEditor extends ConsumerStatefulWidget {
  const RequestTypeEditor({super.key, required this.groupId, this.existing});

  final String groupId;
  final RequestType? existing;

  @override
  ConsumerState<RequestTypeEditor> createState() => _RequestTypeEditorState();
}

class _RequestTypeEditorState extends ConsumerState<RequestTypeEditor> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late bool _blocks = widget.existing?.makesUnavailable ?? true;
  late bool _active = widget.existing?.active ?? true;
  late final _approvers = <String>{
    for (final a in widget.existing?.approvers ?? const []) a.id,
  };
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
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
            makesUnavailable: _blocks,
            approvers: _approvers.toList(),
            active: _active,
          );
      if (mounted) context.pop();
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
    final members =
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ?? const [];
    final builtIn = widget.existing != null && widget.existing!.kind != 'OTHER';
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
          SwitchListTile(
            key: const Key('request-type-blocks'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.requestTypeBlocks),
            subtitle: Text(l10n.requestTypeBlocksHelp),
            value: _blocks,
            onChanged: builtIn ? null : (v) => setState(() => _blocks = v),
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
          Text(
            l10n.requestTypeWhoConfirms,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            l10n.requestTypeWhoConfirmsHelp,
            style: Theme.of(context).textTheme.bodySmall,
          ),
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
        ],
      ),
    );
  }
}
