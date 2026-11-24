import 'package:dutylink/features/health/health_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final valid = {
    'status': 'ok',
    'service': 'dutylink-supabase',
    'version': '1',
    'time': '2026-11-23T18:53:01.171Z',
  };

  test('parses the payload returned by public.health()', () async {
    final repo = HealthRepository(() async => valid);
    final status = await repo.check();
    expect(status.isOk, isTrue);
    expect(status.service, 'dutylink-supabase');
    expect(status.time.toUtc().year, 2026);
  });

  test('rejects a payload with the wrong shape', () async {
    final repo = HealthRepository(() async => {'status': 'ok'});
    expect(repo.check(), throwsFormatException);
  });

  test('rejects a non-object payload', () async {
    final repo = HealthRepository(() async => 'nope');
    expect(repo.check(), throwsFormatException);
  });

  test('fails when the status is not ok', () async {
    final repo = HealthRepository(() async => {...valid, 'status': 'down'});
    expect(repo.check(), throwsStateError);
  });

  test('propagates network errors', () async {
    final repo = HealthRepository(() async => throw Exception('offline'));
    expect(repo.check(), throwsException);
  });
}
