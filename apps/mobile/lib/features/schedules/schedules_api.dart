import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import '../duties/routine.dart';
import 'schedules_models.dart';

/// Everything the app does with schedules. The database decides who may do what and
/// which assignments conflict; the app only shows the answers.
abstract class SchedulesApi {
  Future<List<ScheduleSummary>> schedules(String groupId);
  Future<String> createSchedule(
    String groupId, {
    required String name,
    required List<String> dutyIds,
    required String period,
    required DateTime start,
  });
  Future<ScheduleBoard> board(String scheduleId);
  Future<List<Candidate>> candidates(String slotId);
  Future<ApplyResult> apply(
    String scheduleId,
    List<Map<String, dynamic>> ops, {
    String? overrideReason,
  });
  Future<AutoFillResult> autoFill(
    String scheduleId, {
    bool onlyEmpty = true,
    List<DateTime> dates = const [],
  });
  Future<void> acquireLock(String scheduleId);
  Future<void> releaseLock(String scheduleId);
  Future<void> deleteSchedule(String scheduleId);
  Future<void> archiveSchedule(String scheduleId);
}

class SupabaseSchedulesApi implements SchedulesApi {
  SupabaseSchedulesApi(this._client);

  final SupabaseClient _client;

  List<Map<String, dynamic>> _rows(dynamic data) =>
      (data as List).cast<Map<String, dynamic>>();

  @override
  Future<List<ScheduleSummary>> schedules(String groupId) async => _rows(
    await _client.rpc('list_schedules', params: {'p_group': groupId}),
  ).map(ScheduleSummary.fromJson).toList();

  @override
  Future<String> createSchedule(
    String groupId, {
    required String name,
    required List<String> dutyIds,
    required String period,
    required DateTime start,
  }) async =>
      await _client.rpc(
            'create_schedule',
            params: {
              'p_group': groupId,
              'p_name': name,
              'p_duty_ids': dutyIds,
              'p_period': period,
              'p_start': isoDay(start),
            },
          )
          as String;

  @override
  Future<ScheduleBoard> board(String scheduleId) async =>
      ScheduleBoard.fromJson(
        await _client.rpc('get_schedule', params: {'p_schedule': scheduleId})
            as Map<String, dynamic>,
      );

  @override
  Future<List<Candidate>> candidates(String slotId) async => _rows(
    await _client.rpc('get_slot_candidates', params: {'p_slot': slotId}),
  ).map(Candidate.fromJson).toList();

  @override
  Future<ApplyResult> apply(
    String scheduleId,
    List<Map<String, dynamic>> ops, {
    String? overrideReason,
  }) async => ApplyResult.fromJson(
    await _client.rpc(
          'apply_assignments',
          params: {
            'p_schedule': scheduleId,
            'p_ops': ops,
            'p_override_reason': overrideReason,
          },
        )
        as Map<String, dynamic>,
  );

  @override
  Future<AutoFillResult> autoFill(
    String scheduleId, {
    bool onlyEmpty = true,
    List<DateTime> dates = const [],
  }) async => AutoFillResult.fromJson(
    await _client.rpc(
          'auto_fill_schedule',
          params: {
            'p_schedule': scheduleId,
            'p_options': {
              'only_empty': onlyEmpty,
              if (dates.isNotEmpty) 'dates': dates.map(isoDay).toList(),
            },
          },
        )
        as Map<String, dynamic>,
  );

  @override
  Future<void> acquireLock(String scheduleId) async {
    await _client.rpc(
      'acquire_schedule_lock',
      params: {'p_schedule': scheduleId},
    );
  }

  @override
  Future<void> releaseLock(String scheduleId) async {
    await _client.rpc(
      'release_schedule_lock',
      params: {'p_schedule': scheduleId},
    );
  }

  @override
  Future<void> deleteSchedule(String scheduleId) async {
    await _client.rpc('delete_schedule', params: {'p_schedule': scheduleId});
  }

  @override
  Future<void> archiveSchedule(String scheduleId) async {
    await _client.rpc('archive_schedule', params: {'p_schedule': scheduleId});
  }
}

final schedulesApiProvider = Provider<SchedulesApi>(
  (ref) => SupabaseSchedulesApi(ref.watch(supabaseClientProvider)),
);

final schedulesProvider = FutureProvider.autoDispose
    .family<List<ScheduleSummary>, String>(
      (ref, groupId) => ref.watch(schedulesApiProvider).schedules(groupId),
    );
