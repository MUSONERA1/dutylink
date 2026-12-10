import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../duties/duties_api.dart';
import '../duties/routine.dart';
import '../groups/group_widgets.dart';
import '../groups/groups_api.dart';
import '../groups/permissions.dart';
import 'schedules_api.dart';

/// Choose duties, Daily or Weekly and a start date; the empty board is built from the saved
/// posts, shifts and routines.
class NewScheduleScreen extends ConsumerStatefulWidget {
  const NewScheduleScreen({super.key, required this.groupId, this.today});

  final String groupId;

  /// Fixed "today" for tests.
  final DateTime? today;

  @override
  ConsumerState<NewScheduleScreen> createState() => _NewScheduleScreenState();
}

class _NewScheduleScreenState extends ConsumerState<NewScheduleScreen> {
  final _name = TextEditingController();
  final _duties = <String>{};
  String _period = 'WEEKLY';
  late DateTime _start = _initialStart();
  bool _nameTouched = false;
  bool _withCode = false;
  bool _saving = false;
  String? _error;

  DateTime _initialStart() {
    final t = widget.today ?? DateTime.now();
    return DateTime.utc(t.year, t.month, t.day);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _defaultName(BuildContext context) {
    final fmt = DateFormat.MMMd(Localizations.localeOf(context).toString());
    final l10n = AppLocalizations.of(context);
    final word = switch (_period) {
      'DAILY' => l10n.periodDay,
      'TWO_WEEKS' => l10n.periodTwoWeeks,
      'MONTHLY' => l10n.periodMonth,
      _ => l10n.periodWeek,
    };
    return '$word ${fmt.format(_start)}';
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    if (_duties.isEmpty) {
      setState(() => _error = l10n.scheduleChooseDuty);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      final id = await ref
          .read(schedulesApiProvider)
          .createSchedule(
            widget.groupId,
            name: _name.text.trim().isEmpty
                ? _defaultName(context)
                : _name.text.trim(),
            dutyIds: _duties.toList(),
            period: _period,
            start: _start,
          );
      if (_withCode) {
        // Other groups of the community can now join with the code.
        await ref.read(schedulesApiProvider).enableJoint(id);
      }
      ref.invalidate(schedulesProvider(widget.groupId));
      if (mounted) {
        context.pushReplacement('/groups/${widget.groupId}/schedules/$id');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e);
      }
    }
  }

  /// A group in a community whose scheduler may start joint scheduling.
  bool _canShareWithCode(WidgetRef ref) {
    final inCommunity = ref
        .watch(myGroupsProvider)
        .valueOrNull
        ?.any((g) => g.id == widget.groupId && g.communityId != null);
    final allowed = ref
        .watch(permissionsProvider(widget.groupId))
        .valueOrNull
        ?.can(GroupPermission.jointSchedule);
    return (inCommunity ?? false) && (allowed ?? false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tree = ref.watch(dutyTreeProvider(widget.groupId));
    final fmt = DateFormat.yMMMEd(Localizations.localeOf(context).toString());

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.scheduleNew),
        actions: [
          IconButton(
            key: const Key('ready-list'),
            tooltip: l10n.readyTitle,
            icon: const Icon(Icons.how_to_reg_outlined),
            onPressed: () => context.push('/groups/${widget.groupId}/ready'),
          ),
        ],
      ),
      body: tree.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(groupErrorMessage(l10n, e))),
        data: (duties) {
          final usable = duties.where((d) => d.enabled).toList();
          if (usable.isEmpty) {
            // A dead end is no help to somebody new: offer the next step right here.
            final canCreateDuty =
                ref
                    .watch(permissionsProvider(widget.groupId))
                    .valueOrNull
                    ?.can(GroupPermission.manageDuties) ??
                false;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.assignment_outlined, size: 48),
                    const SizedBox(height: 12),
                    Text(l10n.scheduleNoDuties, textAlign: TextAlign.center),
                    if (canCreateDuty) ...[
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        key: const Key('create-duty-first'),
                        style: compactButton,
                        onPressed: () async {
                          await context.push(
                            '/groups/${widget.groupId}/duties',
                          );
                          ref.invalidate(dutyTreeProvider(widget.groupId));
                        },
                        icon: const Icon(Icons.add),
                        label: Text(l10n.scheduleCreateDuty),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                key: const Key('schedule-name'),
                controller: _name,
                maxLength: 80,
                onChanged: (_) => _nameTouched = true,
                decoration: InputDecoration(
                  labelText: l10n.scheduleName,
                  hintText: _nameTouched ? null : _defaultName(context),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.scheduleChooseDuties,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              for (final d in usable)
                CheckboxListTile(
                  key: Key('pick-duty-${d.name}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(d.name),
                  subtitle: Text(l10n.dutyPostCount(d.posts.length)),
                  value: _duties.contains(d.id),
                  onChanged: (on) => setState(() {
                    if (on == true) {
                      _duties.add(d.id);
                    } else {
                      _duties.remove(d.id);
                    }
                  }),
                ),
              // The posts of a chosen duty: a drop-down you can open to switch posts on or off and
              // close again, so there is room to choose the next duty.
              for (final d in usable.where((d) => _duties.contains(d.id)))
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: ExpansionTile(
                    key: PageStorageKey('posts-${d.id}'),
                    initiallyExpanded: true,
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.schedulePostsOf(d.name),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    subtitle: Text(
                      l10n.schedulePostsOn(
                        d.posts.where((p) => p.enabled).length,
                        d.posts.length,
                      ),
                    ),
                    children: [
                      for (final p in d.posts)
                        SwitchListTile(
                          key: Key('post-${d.name}-${p.name}'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(p.name),
                          subtitle: Text(
                            p.shifts
                                .map((s) => '${s.name} ×${s.manpower}')
                                .join(', '),
                          ),
                          value: p.enabled,
                          onChanged: (on) async {
                            await ref
                                .read(dutiesApiProvider)
                                .setPostEnabled(p.id, on);
                            ref.invalidate(dutyTreeProvider(widget.groupId));
                          },
                        ),
                    ],
                  ),
                ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 12),
              // How long the roster runs: a day, a week, two weeks or a month from the start day.
              Text(
                l10n.schedulePeriod,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final (value, label) in [
                    ('DAILY', l10n.scheduleOneDay),
                    ('WEEKLY', l10n.scheduleOneWeek),
                    ('TWO_WEEKS', l10n.scheduleTwoWeeks),
                    ('MONTHLY', l10n.scheduleOneMonth),
                  ])
                    ChoiceChip(
                      key: Key('period-$value'),
                      label: Text(label),
                      selected: _period == value,
                      onSelected: (_) => setState(() => _period = value),
                    ),
                ],
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: Text(
                  _period == 'DAILY'
                      ? l10n.scheduleDateOfDuty
                      : l10n.scheduleStartDate,
                ),
                subtitle: Text(fmt.format(_start)),
                onTap: () async {
                  final now = DateTime.now();
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _start,
                    firstDate: DateTime(now.year - 1),
                    lastDate: DateTime(now.year + 3),
                  );
                  if (d != null) {
                    setState(
                      () => _start = DateTime.utc(d.year, d.month, d.day),
                    );
                  }
                },
              ),
              if (_canShareWithCode(ref))
                SwitchListTile(
                  key: const Key('with-code'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.jointShareWithCode),
                  subtitle: Text(l10n.jointShareWithCodeHelp),
                  value: _withCode,
                  onChanged: (v) => setState(() => _withCode = v),
                ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('create-schedule'),
                onPressed: _saving ? null : _create,
                child: Text(l10n.scheduleCreate),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Used by the tests to describe the period.
String periodLabel(AppLocalizations l10n, String period) => switch (period) {
  'DAILY' => l10n.routineDaily,
  'TWO_WEEKS' => l10n.scheduleTwoWeeks,
  'MONTHLY' => l10n.scheduleOneMonth,
  _ => l10n.routineWeekly,
};

/// Dates as the server expects them.
String startParam(DateTime d) => isoDay(d);
