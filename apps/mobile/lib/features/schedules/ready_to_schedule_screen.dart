import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/groups_models.dart';
import '../profile/avatar_view.dart';

abstract class SchedulableApi {
  /// Puts a member on (ready to be scheduled) or off.
  Future<void> set(String groupId, String userId, bool ready);
}

class SupabaseSchedulableApi implements SchedulableApi {
  SupabaseSchedulableApi(this._ref);

  final Ref _ref;

  @override
  Future<void> set(String groupId, String userId, bool ready) async {
    await _ref
        .read(supabaseClientProvider)
        .rpc(
          'set_member_schedulable',
          params: {'p_group': groupId, 'p_user': userId, 'p_value': ready},
        );
  }
}

final schedulableApiProvider = Provider<SchedulableApi>(
  (ref) => SupabaseSchedulableApi(ref),
);

/// Every member of the group with a switch: on, the member can be put on schedules (by hand or
/// automatically); off, never. For the people who schedule and the admin.
class ReadyToScheduleScreen extends ConsumerStatefulWidget {
  const ReadyToScheduleScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<ReadyToScheduleScreen> createState() =>
      _ReadyToScheduleScreenState();
}

class _ReadyToScheduleScreenState extends ConsumerState<ReadyToScheduleScreen> {
  /// Switches changed here, shown at once while the server is told.
  final _changed = <String, bool>{};
  final _search = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _ready(GroupMemberView m) => _changed[m.userId] ?? m.schedulable;

  Future<void> _set(List<GroupMemberView> who, bool ready) async {
    final api = ref.read(schedulableApiProvider);
    final todo = who.where((m) => _ready(m) != ready).toList();
    if (todo.isEmpty) return;
    setState(() {
      _busy = true;
      for (final m in todo) {
        _changed[m.userId] = ready;
      }
    });
    try {
      for (final m in todo) {
        await api.set(widget.groupId, m.userId, ready);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          for (final m in todo) {
            _changed.remove(m.userId);
          }
        });
        showError(context, e);
      }
    } finally {
      ref.invalidate(groupMembersProvider(widget.groupId));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final members = ref.watch(groupMembersProvider(widget.groupId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.readyTitle)),
      body: members.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (all) {
          final active = all.where((m) => m.status == 'ACTIVE').toList();
          final q = _search.text.trim().toLowerCase();
          final shown = q.isEmpty
              ? active
              : active
                    .where((m) => m.displayName.toLowerCase().contains(q))
                    .toList();
          final ready = active.where(_ready).length;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(l10n.readyHelp, style: text.bodyMedium),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  l10n.readyCount(ready, active.length),
                  key: const Key('ready-count'),
                  style: text.titleMedium,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  key: const Key('ready-search'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: l10n.contactsSearch,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('ready-all-on'),
                      onPressed: _busy ? null : () => _set(shown, true),
                      icon: const Icon(Icons.toggle_on_outlined),
                      label: Text(l10n.readyAllOn),
                    ),
                    OutlinedButton.icon(
                      key: const Key('ready-all-off'),
                      onPressed: _busy ? null : () => _set(shown, false),
                      icon: const Icon(Icons.toggle_off_outlined),
                      label: Text(l10n.readyAllOff),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              for (final m in shown)
                SwitchListTile(
                  key: Key('ready-${m.displayName}'),
                  secondary: AvatarView(
                    name: m.displayName,
                    photoPath: m.photoPath,
                    radius: 20,
                  ),
                  title: Text(m.displayName),
                  subtitle: Text(
                    [
                      ?m.rankTitle,
                      _ready(m) ? l10n.readyOn : l10n.readyOff,
                    ].join(' · '),
                    style: TextStyle(color: _ready(m) ? statusOk : textMuted),
                  ),
                  value: _ready(m),
                  onChanged: _busy ? null : (v) => _set([m], v),
                ),
            ],
          );
        },
      ),
    );
  }
}
