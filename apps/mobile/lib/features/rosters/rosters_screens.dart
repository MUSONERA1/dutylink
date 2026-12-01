import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/permissions.dart';
import '../profile/avatar_view.dart';
import 'rosters_api.dart';
import 'table_screen.dart';

/// The tables of a group. Everybody sees them; the admin (and whom the admin allows) makes and fills
/// them.
class RostersScreen extends ConsumerWidget {
  const RostersScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(rostersProvider(groupId));
    final perms = ref.watch(permissionsProvider(groupId)).valueOrNull;
    final isAdmin =
        ref
            .watch(myGroupsProvider)
            .valueOrNull
            ?.where((g) => g.id == groupId)
            .firstOrNull
            ?.isAdmin ??
        false;
    final canMake =
        isAdmin || (perms?.can(GroupPermission.manageTables) ?? false);
    Future<void> newTable() async {
      await context.push('/groups/$groupId/tables/new');
      ref.invalidate(rostersProvider(groupId));
    }

    void openData() => context.push('/groups/$groupId/tables/data');
    String describe(Roster r) => [
      l10n.tableSize(r.layout.rows, r.layout.cols),
      r.layout.periodDays == 7 && r.layout.startMonday
          ? l10n.tableWeekly
          : l10n.tableEveryDays(r.layout.periodDays),
      if (r.lastSharedStart != null)
        l10n.weekTableLastShared(
          periodLabel(
            context,
            r.layout,
            r.lastSharedStart!,
            r.lastSharedEnd ?? r.lastSharedStart!,
          ),
        ),
    ].join(' · ');
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.weekTablesTitle),
        actions: [
          if (canMake)
            IconButton(
              key: const Key('roster-data'),
              tooltip: l10n.tablesData,
              onPressed: openData,
              icon: const Icon(Icons.dataset_outlined),
            ),
          if (isAdmin)
            IconButton(
              key: const Key('table-makers'),
              tooltip: l10n.weekTablesWhoCanMake,
              onPressed: () => context.push('/groups/$groupId/tables/makers'),
              icon: const Icon(Icons.manage_accounts_outlined),
            ),
        ],
      ),
      floatingActionButton: canMake
          ? FloatingActionButton.extended(
              heroTag: null,
              key: const Key('roster-new'),
              onPressed: newTable,
              icon: const Icon(Icons.table_chart_outlined),
              label: Text(l10n.weekTableNew),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(rostersProvider(groupId));
          await ref.read(rostersProvider(groupId).future);
        },
        child: list.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(groupErrorMessage(l10n, e)),
              ),
            ],
          ),
          data: (rosters) => Readable(
            child: rosters.isEmpty
                ? ListView(
                    children: [
                      EmptyState(
                        key: const Key('roster-steps'),
                        icon: Icons.table_chart_outlined,
                        title: l10n.weekTablesEmpty,
                        body: canMake ? l10n.tablesSteps : null,
                        action: canMake
                            ? Wrap(
                                alignment: WrapAlignment.center,
                                spacing: Space.m,
                                runSpacing: Space.s,
                                children: [
                                  OutlinedButton.icon(
                                    key: const Key('roster-data-empty'),
                                    style: compactButton,
                                    onPressed: openData,
                                    icon: const Icon(Icons.dataset_outlined),
                                    label: Text(l10n.tablesMakeData),
                                  ),
                                  FilledButton.icon(
                                    key: const Key('roster-new-empty'),
                                    style: compactButton,
                                    onPressed: newTable,
                                    icon: const Icon(Icons.add),
                                    label: Text(l10n.weekTableNew),
                                  ),
                                ],
                              )
                            : null,
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      Space.l,
                      Space.m,
                      Space.l,
                      96,
                    ),
                    children: [
                      for (final r in rosters)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Space.m),
                          child: SurfaceCard(
                            key: ValueKey('roster-${r.name}'),
                            padding: EdgeInsets.zero,
                            child: ListRow(
                              icon: Icons.table_chart_outlined,
                              title: r.name,
                              subtitle: describe(r),
                              onTap: () => context.push(
                                '/groups/$groupId/tables/${r.id}',
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// The admin decides who may make and fill tables (besides the admin).
class TableMakersScreen extends ConsumerStatefulWidget {
  const TableMakersScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<TableMakersScreen> createState() => _TableMakersScreenState();
}

class _TableMakersScreenState extends ConsumerState<TableMakersScreen> {
  Set<String>? _makers;

  @override
  void initState() {
    super.initState();
    ref
        .read(rostersApiProvider)
        .tableMakers(widget.groupId)
        .then((m) => mounted ? setState(() => _makers = m) : null)
        .catchError((Object e) {
          if (mounted) showError(context, e);
          return null;
        });
  }

  Future<void> _set(String userId, bool on) async {
    try {
      await ref
          .read(rostersApiProvider)
          .setTableMaker(widget.groupId, userId, on);
      setState(() {
        if (on) {
          _makers!.add(userId);
        } else {
          _makers!.remove(userId);
        }
      });
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final members =
        ref.watch(groupMembersProvider(widget.groupId)).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.weekTablesWhoCanMake)),
      body: _makers == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.weekTablesWhoCanMakeHelp),
                ),
                for (final m in members)
                  SwitchListTile(
                    key: Key('maker-${m.displayName}'),
                    secondary: AvatarView(
                      name: m.displayName,
                      photoPath: m.photoPath,
                      radius: 18,
                    ),
                    title: Text(m.displayName),
                    subtitle: m.isAdmin
                        ? Text(l10n.weekTablesAdminAlways)
                        : null,
                    value: m.isAdmin || _makers!.contains(m.userId),
                    onChanged: m.isAdmin ? null : (on) => _set(m.userId, on),
                  ),
              ],
            ),
    );
  }
}
