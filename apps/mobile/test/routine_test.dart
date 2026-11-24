import 'dart:convert';
import 'dart:io';

import 'package:dutylink/features/duties/routine.dart';
import 'package:flutter_test/flutter_test.dart';

/// The same vectors the SQL engine is tested with (supabase/tests/routine_vectors.json).
void main() {
  final file = File('../../supabase/tests/routine_vectors.json');
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

  group('routine engine matches the shared vectors', () {
    for (final v in (json['vectors'] as List).cast<Map<String, dynamic>>()) {
      test('${v['name']}: ${v['rrule']}', () {
        final routine = Routine.parse(v['rrule'] as String);
        final got = routine
            .dates(
              start: parseDay(v['start'] as String),
              endsOn: v['endsOn'] == null
                  ? null
                  : parseDay(v['endsOn'] as String),
              exDates: (v['exDates'] as List).map((e) => parseDay(e as String)),
              from: parseDay(v['from'] as String),
              to: parseDay(v['to'] as String),
            )
            .map(isoDay)
            .toList();
        expect(got, (v['expected'] as List).cast<String>());
      });
    }
  });

  group('validation matches the server', () {
    for (final bad in (json['invalid'] as List).cast<String>()) {
      test('rejects ${jsonEncode(bad)}', () {
        expect(Routine.isValid(bad), isFalse);
      });
    }
    for (final ok in (json['validExtra'] as List).cast<String>()) {
      test('accepts $ok', () {
        expect(Routine.isValid(ok), isTrue);
      });
    }
    test('accepts lower case and spaces', () {
      expect(Routine.isValid('  freq=weekly;byday=mo  '), isTrue);
    });
  });

  group('round trip', () {
    for (final rule in [
      'FREQ=DAILY',
      'FREQ=DAILY;INTERVAL=2',
      'FREQ=WEEKLY;INTERVAL=3;BYDAY=TU',
      'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR',
      'FREQ=MONTHLY;BYDAY=1MO,-1FR',
      'FREQ=MONTHLY;BYMONTHDAY=1,15,-1',
    ]) {
      test(rule, () => expect(Routine.parse(rule).toRrule(), rule));
    }
  });

  test('the spec example: every Tuesday of every 3rd week from 1 Dec 2026', () {
    final r = Routine.parse('FREQ=WEEKLY;INTERVAL=3;BYDAY=TU');
    final next = r
        .nextDates(
          start: parseDay('2026-12-01'),
          from: parseDay('2026-12-01'),
          n: 3,
        )
        .map(isoDay);
    expect(next, ['2026-12-01', '2026-12-22', '2027-01-12']);
  });

  test('next dates stop at the end date', () {
    final r = Routine.daily;
    final next = r.nextDates(
      start: parseDay('2026-12-01'),
      endsOn: parseDay('2026-12-03'),
      from: parseDay('2026-12-01'),
    );
    expect(next, hasLength(3));
  });
}
