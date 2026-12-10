import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../l10n/app_localizations.dart';
import '../duties/duties_screen.dart';
import '../duties/routine.dart';
import '../groups/group_widgets.dart';
import '../insights/swaps_screen.dart';
import '../home/attention.dart';
import '../profile/avatar_view.dart';
import '../profile/profile.dart';
import '../tasks/my_tasks_section.dart';
import 'my_duties_api.dart';
import 'my_duties_models.dart';
import '../communities/community_admin_area.dart';

/// "My Duties & Tasks": what I work next, across every group I belong to.
/// Tasks join this tab in a later step.
class MyDutiesScreen extends ConsumerStatefulWidget {
  const MyDutiesScreen({super.key});

  @override
  ConsumerState<MyDutiesScreen> createState() => _MyDutiesScreenState();
}

class _MyDutiesScreenState extends ConsumerState<MyDutiesScreen> {
  bool _calendar = false;
  DateTime? _month;
  DateTime? _selected;

  DateTime _today(DateTime now) => DateTime.utc(now.year, now.month, now.day);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(nowProvider);
    final today = _today(now);
    final month = _month ?? DateTime.utc(today.year, today.month);
    final unread =
        ref
            .watch(notificationsProvider)
            .valueOrNull
            ?.where((n) => n.unread)
            .length ??
        0;

    // The list shows the next 30 days; the calendar shows the chosen month.
    final range = _calendar
        ? (
            from: isoDay(month),
            to: isoDay(DateTime.utc(month.year, month.month + 1, 0)),
          )
        : (
            from: isoDay(today),
            to: isoDay(today.add(const Duration(days: 30))),
          );
    final duties = ref.watch(myDutiesProvider(range));
    // The card at the top always looks at the next 30 days, in either view.
    final upcoming = ref.watch(
      myDutiesProvider((
        from: isoDay(today.subtract(const Duration(days: 1))),
        to: isoDay(today.add(const Duration(days: 30))),
      )),
    );

    final actions = [
      IconButton(
        key: const Key('toggle-calendar'),
        color: onBrand,
        tooltip: _calendar ? l10n.myDutiesList : l10n.myDutiesCalendar,
        onPressed: () => setState(() {
          _calendar = !_calendar;
          _selected = null;
        }),
        icon: Icon(_calendar ? Icons.view_list : Icons.calendar_month),
      ),
      IconButton(
        key: const Key('notifications-bell'),
        color: onBrand,
        tooltip: l10n.notificationsTitle,
        onPressed: () => context.push('/notifications'),
        icon: Badge(
          isLabelVisible: unread > 0,
          label: Text('$unread'),
          child: const Icon(Icons.notifications_outlined),
        ),
      ),
    ];

    // No top bar: Home opens on the navy greeting, under a light status bar.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(myDutiesProvider);
            ref.invalidate(notificationsProvider);
            ref.invalidate(attentionProvider);
          },
          child: Readable(
            child: ListView(
              padding: const EdgeInsets.only(bottom: Space.xl),
              children: [
                _Greeting(
                  duties: upcoming.valueOrNull ?? const [],
                  now: now,
                  actions: actions,
                ),
                // Home: what to do now, what waits for me, then my tasks and duties.
                const QuickActions(),
                const AttentionSection(),
                // For community admins: their communities, groups and what they gave them.
                const CommunityAdminArea(),
                const MyTasksSection(),
                if (_calendar)
                  _MonthGrid(
                    month: month,
                    today: today,
                    duties: duties.valueOrNull ?? const [],
                    selected: _selected,
                    onSelect: (d) => setState(() => _selected = d),
                    onMonth: (m) => setState(() {
                      _month = m;
                      _selected = null;
                    }),
                  ),
                duties.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(groupErrorMessage(l10n, e)),
                  ),
                  data: (all) {
                    final shown = _calendar && _selected != null
                        ? all.where((d) => d.date == _selected).toList()
                        : all;
                    if (shown.isEmpty) {
                      return EmptyState(
                        icon: Icons.event_available_outlined,
                        title: l10n.myDutiesNone,
                      );
                    }
                    return _DutyList(duties: shown, today: today);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String countdownText(AppLocalizations l10n, Duration d) {
  if (d.inHours >= 48) return l10n.countdownDays(d.inDays);
  if (d.inMinutes >= 60) {
    return l10n.countdownHours(d.inHours, d.inMinutes % 60);
  }
  return l10n.countdownMinutes(d.inMinutes < 1 ? 1 : d.inMinutes);
}

/// The top of Home: a navy gradient with my photo, a greeting, the date, and the duty I am on right
/// now (or the next one, with a countdown).
class _Greeting extends ConsumerWidget {
  const _Greeting({
    required this.duties,
    required this.now,
    required this.actions,
  });

  final List<MyDuty> duties;
  final DateTime now;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final me = ref.watch(profileProvider).valueOrNull;
    final local = now.toLocal();
    final hello = local.hour < 12
        ? l10n.homeGoodMorning
        : (local.hour < 18 ? l10n.homeGoodAfternoon : l10n.homeGoodEvening);
    final name = me?.displayName.trim() ?? '';
    final active = duties
        .where((d) => !d.startsAt.isAfter(now) && d.endsAt.isAfter(now))
        .firstOrNull;
    final next = duties.where((d) => d.startsAt.isAfter(now)).firstOrNull;
    final duty = active ?? next;
    const soft = Color(0xD9FFFFFF);
    return Container(
      key: const Key('home-greeting'),
      decoration: BoxDecoration(
        gradient: brandGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        Space.l,
        MediaQuery.paddingOf(context).top + Space.s,
        Space.s,
        Space.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(color: white, shape: BoxShape.circle),
                child: AvatarView(
                  name: name.isEmpty ? 'D' : name,
                  photoPath: me?.photoPath,
                  radius: 22,
                ),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(hello, style: text.bodyMedium?.copyWith(color: soft)),
                    Text(
                      name.isEmpty ? l10n.tabHome : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleLarge?.copyWith(
                        color: onBrand,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              ...actions,
            ],
          ),
          const SizedBox(height: Space.l),
          Text(
            DateFormat.MMMMEEEEd(
              Localizations.localeOf(context).toString(),
            ).format(local),
            style: text.labelLarge?.copyWith(color: soft),
          ),
          const SizedBox(height: Space.m),
          // The duty of the moment, on a lighter glass card.
          Container(
            margin: const EdgeInsets.only(right: Space.s),
            padding: const EdgeInsets.all(Space.l),
            decoration: BoxDecoration(
              color: onBrand.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(Radii.l),
              border: Border.all(color: onBrand.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: white,
                    borderRadius: BorderRadius.circular(Radii.m),
                  ),
                  child: Icon(
                    duty == null
                        ? Icons.wb_sunny_outlined
                        : (active != null
                              ? Icons.play_circle_outline
                              : Icons.schedule),
                    color: navy,
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        active != null
                            ? l10n.myDutiesNow
                            : (next != null
                                  ? l10n.myDutiesNext
                                  : l10n.myDutiesToday),
                        style: text.labelMedium?.copyWith(color: soft),
                      ),
                      const SizedBox(height: 2),
                      if (duty == null)
                        Text(
                          l10n.myDutiesFree,
                          key: const Key('today-card'),
                          style: text.titleMedium?.copyWith(
                            color: onBrand,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      else ...[
                        Text(
                          '${duty.postName} · ${duty.shiftName}',
                          key: const Key('today-card'),
                          style: text.titleMedium?.copyWith(
                            color: onBrand,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${duty.groupName} · ${duty.startLocal}–${duty.endLocal}',
                          style: text.bodySmall?.copyWith(color: soft),
                        ),
                      ],
                    ],
                  ),
                ),
                if (duty != null)
                  Container(
                    margin: const EdgeInsets.only(left: Space.s),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: white,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      active != null
                          ? l10n.myDutiesUntil(duty.endLocal)
                          : l10n.myDutiesStartsIn(
                              countdownText(
                                l10n,
                                duty.startsAt.difference(now),
                              ),
                            ),
                      key: const Key('countdown'),
                      style: text.labelSmall?.copyWith(
                        color: navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DutyList extends StatelessWidget {
  const _DutyList({required this.duties, required this.today});

  final List<MyDuty> duties;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final days = <DateTime, List<MyDuty>>{};
    for (final d in duties) {
      days.putIfAbsent(d.date, () => []).add(d);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in days.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.l,
              Space.xl,
              Space.l,
              Space.s,
            ),
            child: Text(
              entry.key == today
                  ? l10n.myDutiesTodayHeading
                  : entry.key == today.add(const Duration(days: 1))
                  ? l10n.myDutiesTomorrow
                  : DateFormat.MMMEd(locale).format(entry.key),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          for (final d in entry.value) _DutyTile(duty: d),
        ],
      ],
    );
  }
}

class _DutyTile extends ConsumerWidget {
  const _DutyTile({required this.duty});

  final MyDuty duty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Card(
      key: Key('duty-${duty.postName}-${duty.shiftName}-${isoDay(duty.date)}'),
      margin: const EdgeInsets.symmetric(
        horizontal: Space.l,
        vertical: Space.xs,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: colorFromHex(duty.dutyColor)),
            Expanded(
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                title: Text('${duty.postName} · ${duty.shiftName}'),
                subtitle: Text(
                  '${duty.startLocal}–${duty.endLocal} · ${duty.groupName}',
                ),
                children: [
                  if (duty.startsAt.isAfter(ref.watch(nowProvider)))
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: Key('swap-${duty.assignmentId}'),
                        onPressed: () => showRequestSwap(context, ref, duty),
                        icon: const Icon(Icons.swap_horiz),
                        label: Text(l10n.swapRequestAction),
                      ),
                    ),
                  if (duty.coWorkers.isEmpty)
                    ListTile(dense: true, title: Text(l10n.myDutiesAlone))
                  else ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          l10n.myDutiesWith,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                    ),
                    for (final c in duty.coWorkers)
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.person_outline),
                        title: Text(c.name),
                        subtitle: Text(
                          [
                            if (c.rankTitle != null) c.rankTitle!,
                            if (c.groupName != null &&
                                c.groupName != duty.groupName)
                              c.groupName!,
                          ].join(' · '),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.today,
    required this.duties,
    required this.selected,
    required this.onSelect,
    required this.onMonth,
  });

  final DateTime month;
  final DateTime today;
  final List<MyDuty> duties;
  final DateTime? selected;
  final ValueChanged<DateTime?> onSelect;
  final ValueChanged<DateTime> onMonth;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final first = DateTime.utc(month.year, month.month);
    final daysInMonth = DateTime.utc(month.year, month.month + 1, 0).day;
    final offset = first.weekday - 1; // Monday first
    final counts = <int, int>{};
    for (final d in duties) {
      counts[d.date.day] = (counts[d.date.day] ?? 0) + 1;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                key: const Key('month-prev'),
                onPressed: () =>
                    onMonth(DateTime.utc(month.year, month.month - 1)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  DateFormat.yMMMM(locale).format(month),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                key: const Key('month-next'),
                onPressed: () =>
                    onMonth(DateTime.utc(month.year, month.month + 1)),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            children: [
              for (var dow = 1; dow <= 7; dow++)
                Expanded(
                  child: Center(
                    child: Text(
                      DateFormat.E(locale).format(DateTime.utc(2024, 1, dow)),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ),
            ],
          ),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.15,
            children: [
              for (var i = 0; i < offset; i++) const SizedBox.shrink(),
              for (var day = 1; day <= daysInMonth; day++)
                _DayCell(
                  key: Key('calendar-day-$day'),
                  day: day,
                  count: counts[day] ?? 0,
                  isToday: DateTime.utc(month.year, month.month, day) == today,
                  isSelected:
                      selected == DateTime.utc(month.year, month.month, day),
                  onTap: () {
                    final d = DateTime.utc(month.year, month.month, day);
                    onSelect(selected == d ? null : d);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.count,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final int day;
  final int count;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: isSelected ? navy : (count > 0 ? surfaceSoft : null),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isToday ? navy : Colors.transparent,
          width: isToday ? 2 : 0,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$day',
            style: TextStyle(
              color: isSelected ? onBrand : textDark,
              fontWeight: count > 0 ? FontWeight.w800 : FontWeight.w400,
            ),
          ),
          if (count > 0)
            Container(
              key: Key('marker-$day'),
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? white : navy,
              ),
            ),
        ],
      ),
    ),
  );
}
