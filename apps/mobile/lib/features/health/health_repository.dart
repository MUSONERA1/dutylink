import 'package:supabase_flutter/supabase_flutter.dart';

/// Result of the public.health() SQL function.
class HealthStatus {
  const HealthStatus({
    required this.status,
    required this.service,
    required this.version,
    required this.time,
  });

  final String status;
  final String service;
  final String version;
  final DateTime time;

  bool get isOk => status == 'ok';

  factory HealthStatus.fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('health() did not return an object');
    }
    final status = json['status'];
    final service = json['service'];
    final version = json['version'];
    final time = json['time'];
    if (status is! String ||
        service is! String ||
        version is! String ||
        time is! String) {
      throw const FormatException('health() returned an unexpected shape');
    }
    return HealthStatus(
      status: status,
      service: service,
      version: version,
      time: DateTime.parse(time),
    );
  }
}

/// Calls public.health(), which proves the Supabase project is reachable.
class HealthRepository {
  HealthRepository(this._call);

  factory HealthRepository.supabase(SupabaseClient client) =>
      HealthRepository(() => client.rpc('health'));

  final Future<Object?> Function() _call;

  Future<HealthStatus> check() async {
    final status = HealthStatus.fromJson(await _call());
    if (!status.isOk) {
      throw StateError('health() reported status "${status.status}"');
    }
    return status;
  }
}
