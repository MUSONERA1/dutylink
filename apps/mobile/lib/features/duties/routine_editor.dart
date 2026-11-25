import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import 'routine.dart';

/// Everything that decides on which days a post (or shift) happens.
class RoutineValue {
  const RoutineValue({
    required this.routine,
    required this.start,
    this.end,
    this.exDates = const [],
  });

  final Routine routine;
  final DateTime start;
  final DateTime? end;
  final List<DateTime> exDates;

  RoutineValue copyWith({
    Routine? routine,
    DateTime? start,
    DateTime? end,
    bool clearEnd = false,
    List<DateTime>? exDates,
  }) => RoutineValue(
    routine: routine ?? this.routine,
    start: start ?? this.start,
    end: clearEnd ? null : (end ?? this.end),
    exDates: exDates ?? this.exDates,
  );
}

String weekdayName(BuildContext context, int dow, {bool short = true}) {
  // 2024-01-01 was a Monday.
  final d = DateTime.utc(2024, 1, dow);
  final locale = Localizations.localeOf(context).toString();
  return DateFormat(short ? 'EEE' : 'EEEE', locale).format(d);
}

String _positionText(AppLocalizations l10n, int ord) =>
    l10n.routinePosition('${ord < 0 ? 'm' : 'p'}${ord.abs()}');

/// "Every Tuesday of every 3rd week" in plain words.
String routineSummary(BuildContext context, Routine r) {
  final l10n = AppLocalizations.of(context);
  switch (r.freq) {
    case RoutineFreq.daily:
      return l10n.routineUnitDay(r.interval);
    case RoutineFreq.weekly:
      final base = l10n.routineUnitWeek(r.interval);
      if (r.byDay.isEmpty) return base;
      final names = (r.byDay.map((e) => e.dow).toList()..sort())
          .map((d) => weekdayName(context, d))
          .join(', ');
      return l10n.routineOnDays(base, names);
    case RoutineFreq.monthly:
      final base = l10n.routineUnitMonth(r.interval);
      if (r.byMonthDay.isNotEmpty) {
        final days = r.byMonthDay
            .map((n) => n == -1 ? l10n.routineLastDay : '$n')
            .join(', ');
        return l10n.routineOnDayOfMonth(base, days);
      }
      if (r.byDay.isNotEmpty) {
        final parts = r.byDay.map(
          (e) =>
              '${_positionText(l10n, e.ord!)} ${weekdayName(context, e.dow, short: false)}',
        );
        return l10n.routineOnNth(base, parts.join(', '));
      }
      return base;
  }
}

/// The routine editor: Repeat Daily / Weekly / Monthly, interval, weekdays, monthly mode,
/// start and end dates, skipped dates, a plain-language summary and the next 10 dates.
class RoutineEditor extends StatelessWidget {
  const RoutineEditor({
    super.key,
    required this.value,
    required this.onChanged,
    this.today,
    this.showSkipDates = true,
  });

  final RoutineValue value;
  final ValueChanged<RoutineValue> onChanged;

  /// Where the preview starts (defaults to today; tests pass a fixed date).
  final DateTime? today;

  /// Posts can skip dates (holidays); tasks cannot.
  final bool showSkipDates;

  Routine get _r => value.routine;

  void _setRoutine(Routine r) => onChanged(value.copyWith(routine: r));

  void _setFreq(RoutineFreq f) {
    if (f == _r.freq) return;
    switch (f) {
      case RoutineFreq.daily:
        _setRoutine(Routine(freq: f, interval: _r.interval));
      case RoutineFreq.weekly:
        _setRoutine(
          Routine(
            freq: f,
            interval: _r.interval,
            byDay: [RoutineDay(value.start.weekday)],
          ),
        );
      case RoutineFreq.monthly:
        _setRoutine(
          Routine(
            freq: f,
            interval: _r.interval,
            byMonthDay: [value.start.day],
          ),
        );
    }
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime initial) {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initial.toLocal(),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    ).then((d) => d == null ? null : DateTime.utc(d.year, d.month, d.day));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final fmt = DateFormat.yMMMEd(locale);
    final now = DateTime.now();
    final from = today ?? DateTime.utc(now.year, now.month, now.day);
    final next = _r.nextDates(
      start: value.start,
      endsOn: value.end,
      exDates: value.exDates,
      from: from,
      n: 10,
    );
    final unit = switch (_r.freq) {
      RoutineFreq.daily => l10n.routineDays,
      RoutineFreq.weekly => l10n.routineWeeks,
      RoutineFreq.monthly => l10n.routineMonths,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.routineRepeat, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SegmentedButton<RoutineFreq>(
          segments: [
            ButtonSegment(
              value: RoutineFreq.daily,
              label: Text(l10n.routineDaily),
            ),
            ButtonSegment(
              value: RoutineFreq.weekly,
              label: Text(l10n.routineWeekly),
            ),
            ButtonSegment(
              value: RoutineFreq.monthly,
              label: Text(l10n.routineMonthly),
            ),
          ],
          selected: {_r.freq},
          onSelectionChanged: (s) => _setFreq(s.first),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(l10n.routineEvery),
            IconButton(
              tooltip: l10n.routineFewer,
              onPressed: _r.interval > 1
                  ? () => _setRoutine(_r.copyWith(interval: _r.interval - 1))
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text(
              '${_r.interval}',
              key: const Key('routine-interval'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            IconButton(
              tooltip: l10n.routineMore,
              onPressed: _r.interval < 99
                  ? () => _setRoutine(_r.copyWith(interval: _r.interval + 1))
                  : null,
              icon: const Icon(Icons.add_circle_outline),
            ),
            Text(unit),
          ],
        ),
        if (_r.freq == RoutineFreq.weekly) ...[
          Wrap(
            spacing: 6,
            children: [
              for (var dow = 1; dow <= 7; dow++)
                FilterChip(
                  key: Key('weekday-$dow'),
                  label: Text(weekdayName(context, dow)),
                  selected: _r.byDay.any((e) => e.dow == dow),
                  onSelected: (on) {
                    final days = [
                      for (final e in _r.byDay)
                        if (e.dow != dow) e,
                      if (on) RoutineDay(dow),
                    ];
                    // At least one weekday must stay selected.
                    if (days.isEmpty) return;
                    _setRoutine(_r.copyWith(byDay: days));
                  },
                ),
            ],
          ),
        ],
        if (_r.freq == RoutineFreq.monthly) ...[
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: true, label: Text(l10n.routineMonthDays)),
              ButtonSegment(
                value: false,
                label: Text(l10n.routineMonthWeekday),
              ),
            ],
            selected: {_r.byDay.isEmpty},
            onSelectionChanged: (s) => _setRoutine(
              s.first
                  ? Routine(
                      freq: RoutineFreq.monthly,
                      interval: _r.interval,
                      byMonthDay: [value.start.day],
                    )
                  : Routine(
                      freq: RoutineFreq.monthly,
                      interval: _r.interval,
                      byDay: [RoutineDay(value.start.weekday, 1)],
                    ),
            ),
          ),
          const SizedBox(height: 8),
          if (_r.byDay.isEmpty)
            Wrap(
              spacing: 4,
              runSpacing: 0,
              children: [
                for (var n = 1; n <= 31; n++)
                  FilterChip(
                    key: Key('monthday-$n'),
                    label: Text('$n'),
                    visualDensity: VisualDensity.compact,
                    selected: _r.byMonthDay.contains(n),
                    onSelected: (on) => _toggleMonthDay(n, on),
                  ),
                FilterChip(
                  key: const Key('monthday-last'),
                  label: Text(l10n.routineLastDay),
                  visualDensity: VisualDensity.compact,
                  selected: _r.byMonthDay.contains(-1),
                  onSelected: (on) => _toggleMonthDay(-1, on),
                ),
              ],
            )
          else
            Row(
              children: [
                DropdownButton<int>(
                  key: const Key('month-position'),
                  value: _r.byDay.first.ord,
                  items: [
                    for (final o in const [1, 2, 3, 4, -1])
                      DropdownMenuItem(
                        value: o,
                        child: Text(_positionText(l10n, o)),
                      ),
                  ],
                  onChanged: (o) => _setRoutine(
                    _r.copyWith(byDay: [RoutineDay(_r.byDay.first.dow, o)]),
                  ),
                ),
                const SizedBox(width: 16),
                DropdownButton<int>(
                  key: const Key('month-weekday'),
                  value: _r.byDay.first.dow,
                  items: [
                    for (var d = 1; d <= 7; d++)
                      DropdownMenuItem(
                        value: d,
                        child: Text(weekdayName(context, d, short: false)),
                      ),
                  ],
                  onChanged: (d) => _setRoutine(
                    _r.copyWith(byDay: [RoutineDay(d!, _r.byDay.first.ord)]),
                  ),
                ),
              ],
            ),
        ],
        const SizedBox(height: 12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: Text(l10n.routineStarts),
          subtitle: Text(fmt.format(value.start)),
          onTap: () async {
            final d = await _pickDate(context, value.start);
            if (d == null) return;
            final end = value.end != null && value.end!.isBefore(d)
                ? null
                : value.end;
            onChanged(
              value.copyWith(start: d, end: end, clearEnd: end == null),
            );
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event_busy),
          title: Text(l10n.routineEnds),
          subtitle: Text(
            value.end == null ? l10n.routineNoEnd : fmt.format(value.end!),
          ),
          trailing: value.end == null
              ? null
              : IconButton(
                  tooltip: l10n.routineNoEnd,
                  icon: const Icon(Icons.close),
                  onPressed: () => onChanged(value.copyWith(clearEnd: true)),
                ),
          onTap: () async {
            final d = await _pickDate(context, value.end ?? value.start);
            if (d == null || d.isBefore(value.start)) return;
            onChanged(value.copyWith(end: d));
          },
        ),
        if (showSkipDates) ...[
          Text(
            l10n.routineSkipDates,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final d in value.exDates)
                InputChip(
                  label: Text(DateFormat.MMMd(locale).format(d)),
                  onDeleted: () => onChanged(
                    value.copyWith(
                      exDates: [
                        for (final x in value.exDates)
                          if (x != d) x,
                      ],
                    ),
                  ),
                ),
              ActionChip(
                key: const Key('add-skip-date'),
                avatar: const Icon(Icons.add, size: 18),
                label: Text(l10n.routineAddSkipDate),
                onPressed: () async {
                  final d = await _pickDate(context, value.start);
                  if (d == null || value.exDates.contains(d)) return;
                  onChanged(
                    value.copyWith(exDates: [...value.exDates, d]..sort()),
                  );
                },
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                routineSummary(context, _r),
                key: const Key('routine-summary'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              Text(l10n.routineNextDates),
              const SizedBox(height: 4),
              if (next.isEmpty)
                Text(l10n.routineNoDates)
              else
                for (final d in next)
                  Text(
                    fmt.format(d),
                    key: Key('routine-next-date-${isoDay(d)}'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
            ],
          ),
        ),
      ],
    );
  }

  void _toggleMonthDay(int n, bool on) {
    final days = [
      for (final x in _r.byMonthDay)
        if (x != n) x,
      if (on) n,
    ];
    if (days.isEmpty) return;
    days.sort((a, b) {
      // Positive days first, "last day" at the end.
      if (a < 0 && b > 0) return 1;
      if (a > 0 && b < 0) return -1;
      return a.compareTo(b);
    });
    _setRoutine(_r.copyWith(byMonthDay: days));
  }
}
