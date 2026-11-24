/// Repeating routines for posts and shifts: the RFC 5545 subset the server understands
/// (FREQ DAILY/WEEKLY/MONTHLY, INTERVAL, BYDAY, BYMONTHDAY).
///
/// The database is the source of truth. This mirror exists so the editor can validate,
/// describe and preview a routine without a round trip; it is tested against the very same
/// vectors (supabase/tests/routine_vectors.json) as the SQL implementation.
///
/// Days are plain calendar dates held as UTC midnight [DateTime]s so that daylight-saving
/// changes can never shift them.
library;

enum RoutineFreq { daily, weekly, monthly }

/// A weekday (1 = Monday .. 7 = Sunday) with an optional position in the month
/// (1..5 from the start, -1..-5 from the end).
class RoutineDay {
  const RoutineDay(this.dow, [this.ord]);

  final int dow;
  final int? ord;

  @override
  bool operator ==(Object other) =>
      other is RoutineDay && other.dow == dow && other.ord == ord;

  @override
  int get hashCode => Object.hash(dow, ord);
}

const _dayCodes = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

/// A calendar date without a time zone.
DateTime dayOf(int y, int m, int d) => DateTime.utc(y, m, d);

DateTime parseDay(String iso) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(iso);
  if (m == null) throw FormatException('not a date: $iso');
  return DateTime.utc(
    int.parse(m.group(1)!),
    int.parse(m.group(2)!),
    int.parse(m.group(3)!),
  );
}

String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Routine {
  const Routine({
    required this.freq,
    this.interval = 1,
    this.byDay = const [],
    this.byMonthDay = const [],
  });

  static const daily = Routine(freq: RoutineFreq.daily);

  final RoutineFreq freq;
  final int interval;
  final List<RoutineDay> byDay;
  final List<int> byMonthDay;

  /// Parses and validates exactly like the server; throws [FormatException] otherwise.
  factory Routine.parse(String rule) {
    if (rule.trim().isEmpty) throw const FormatException('routine is empty');
    RoutineFreq? freq;
    var interval = 1;
    final byDay = <RoutineDay>[];
    final byMonthDay = <int>[];
    final seen = <String>{};
    for (final part in rule.trim().toUpperCase().split(';')) {
      final kv = part.split('=');
      if (kv.length != 2 || kv[0].isEmpty || kv[1].isEmpty) {
        throw FormatException('routine is malformed: $part');
      }
      if (!seen.add(kv[0])) throw FormatException('routine repeats ${kv[0]}');
      switch (kv[0]) {
        case 'FREQ':
          freq = switch (kv[1]) {
            'DAILY' => RoutineFreq.daily,
            'WEEKLY' => RoutineFreq.weekly,
            'MONTHLY' => RoutineFreq.monthly,
            _ => throw FormatException('frequency ${kv[1]} is not supported'),
          };
        case 'INTERVAL':
          if (!RegExp(r'^\d{1,2}$').hasMatch(kv[1]) || int.parse(kv[1]) < 1) {
            throw const FormatException('interval must be 1 to 99');
          }
          interval = int.parse(kv[1]);
        case 'BYDAY':
          for (final token in kv[1].split(',')) {
            final m = RegExp(
              r'^([+-]?\d)?(MO|TU|WE|TH|FR|SA|SU)$',
            ).firstMatch(token);
            if (m == null) throw FormatException('weekday $token is not valid');
            final ord = m.group(1) == null ? null : int.parse(m.group(1)!);
            if (ord != null && (ord == 0 || ord.abs() > 5)) {
              throw FormatException('position ${m.group(1)} is not valid');
            }
            byDay.add(RoutineDay(_dayCodes.indexOf(m.group(2)!) + 1, ord));
          }
        case 'BYMONTHDAY':
          for (final token in kv[1].split(',')) {
            if (!RegExp(r'^-?\d{1,2}$').hasMatch(token)) {
              throw FormatException('day $token is not valid');
            }
            final n = int.parse(token);
            if (n == 0 || n.abs() > 31) {
              throw FormatException('day $token is not valid');
            }
            byMonthDay.add(n);
          }
        default:
          throw FormatException('routine part ${kv[0]} is not supported');
      }
    }
    if (freq == null) throw const FormatException('routine needs FREQ');
    switch (freq) {
      case RoutineFreq.daily:
        if (byDay.isNotEmpty || byMonthDay.isNotEmpty) {
          throw const FormatException('a daily routine cannot name days');
        }
      case RoutineFreq.weekly:
        if (byMonthDay.isNotEmpty || byDay.any((e) => e.ord != null)) {
          throw const FormatException('a weekly routine uses plain weekdays');
        }
      case RoutineFreq.monthly:
        if (byDay.isNotEmpty && byMonthDay.isNotEmpty) {
          throw const FormatException(
            'choose either days of the month or a weekday position',
          );
        }
        if (byDay.any((e) => e.ord == null)) {
          throw const FormatException('a monthly weekday needs a position');
        }
    }
    return Routine(
      freq: freq,
      interval: interval,
      byDay: byDay,
      byMonthDay: byMonthDay,
    );
  }

  static bool isValid(String rule) {
    try {
      Routine.parse(rule);
      return true;
    } on FormatException {
      return false;
    }
  }

  /// The rule text stored on the server.
  String toRrule() {
    final parts = [
      'FREQ=${freq.name.toUpperCase()}',
      if (interval != 1) 'INTERVAL=$interval',
      if (byDay.isNotEmpty)
        'BYDAY=${byDay.map((e) => '${e.ord ?? ''}${_dayCodes[e.dow - 1]}').join(',')}',
      if (byMonthDay.isNotEmpty) 'BYMONTHDAY=${byMonthDay.join(',')}',
    ];
    return parts.join(';');
  }

  Routine copyWith({
    RoutineFreq? freq,
    int? interval,
    List<RoutineDay>? byDay,
    List<int>? byMonthDay,
  }) => Routine(
    freq: freq ?? this.freq,
    interval: interval ?? this.interval,
    byDay: byDay ?? this.byDay,
    byMonthDay: byMonthDay ?? this.byMonthDay,
  );

  /// Is [d] a day of this routine? Same rules as `public.routine_occurs`.
  bool occurs(
    DateTime d, {
    required DateTime start,
    DateTime? endsOn,
    Iterable<DateTime> exDates = const [],
  }) {
    if (d.isBefore(start) || (endsOn != null && d.isAfter(endsOn))) {
      return false;
    }
    if (exDates.any((x) => x == d)) return false;
    switch (freq) {
      case RoutineFreq.daily:
        return d.difference(start).inDays % interval == 0;
      case RoutineFreq.weekly:
        final days = byDay.isEmpty ? [start.weekday] : byDay.map((e) => e.dow);
        if (!days.contains(d.weekday)) return false;
        var anchor = start;
        while (!days.contains(anchor.weekday)) {
          anchor = anchor.add(const Duration(days: 1));
        }
        final weeks = _mondayOf(d).difference(_mondayOf(anchor)).inDays ~/ 7;
        return weeks % interval == 0;
      case RoutineFreq.monthly:
        final months = (d.year - start.year) * 12 + (d.month - start.month);
        if (months % interval != 0) return false;
        final lastDom = DateTime.utc(d.year, d.month + 1, 0).day;
        if (byMonthDay.isNotEmpty) {
          return byMonthDay.any(
            (n) => n > 0 ? d.day == n : d.day == lastDom + n + 1,
          );
        }
        if (byDay.isNotEmpty) {
          return byDay.any((e) {
            if (e.dow != d.weekday) return false;
            final ord = e.ord!;
            return ord > 0
                ? ord == (d.day - 1) ~/ 7 + 1
                : ord == -((lastDom - d.day) ~/ 7 + 1);
          });
        }
        return d.day == start.day;
    }
  }

  /// All days of the routine from [from] to [to] (inclusive).
  List<DateTime> dates({
    required DateTime start,
    DateTime? endsOn,
    Iterable<DateTime> exDates = const [],
    required DateTime from,
    required DateTime to,
  }) {
    final out = <DateTime>[];
    var d = from.isBefore(start) ? start : from;
    while (!d.isAfter(to)) {
      if (occurs(d, start: start, endsOn: endsOn, exDates: exDates)) {
        out.add(d);
      }
      d = d.add(const Duration(days: 1));
    }
    return out;
  }

  /// The next [n] days on or after [from] (the editor's "next dates" preview).
  List<DateTime> nextDates({
    required DateTime start,
    DateTime? endsOn,
    Iterable<DateTime> exDates = const [],
    required DateTime from,
    int n = 10,
  }) {
    final out = <DateTime>[];
    var d = from.isBefore(start) ? start : from;
    var steps = 0;
    while (out.length < n &&
        steps <= 3700 &&
        (endsOn == null || !d.isAfter(endsOn))) {
      if (occurs(d, start: start, endsOn: endsOn, exDates: exDates)) {
        out.add(d);
      }
      d = d.add(const Duration(days: 1));
      steps++;
    }
    return out;
  }
}

DateTime _mondayOf(DateTime d) => d.subtract(Duration(days: d.weekday - 1));
