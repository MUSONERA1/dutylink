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
  Future<List<Candidate>> candidates(String slotId, {String? groupId});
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

  // Joint scheduling with other groups of the community, by a code.
  Future<String> enableJoint(String scheduleId);

  /// The host group picks the other groups (stakeholders) of its community.
  Future<void> addStakeholders(String scheduleId, List<String> groupIds);
  Future<void> removeStakeholder(String scheduleId, String groupId);
  Future<void> setJointOptions(
    String scheduleId, {
    DateTime? expiresAt,
    required bool requireApproval,
  });
  Future<String> regenerateJointCode(String scheduleId);
  Future<JointPreview?> previewJoint(String code, String groupId);

  /// NOT_FOUND, JOINED, PENDING or ALREADY.
  Future<JoinResult> joinJoint(String code, String groupId);
  Future<void> decideJoin(String scheduleId, String groupId, bool approve);
  Future<void> leaveJoint(String scheduleId, String groupId);
  Future<void> setGroupReady(String scheduleId, String groupId, bool ready);
  Future<int> finalizeJoint(String scheduleId);
  Future<void> reopenJoint(String scheduleId);
  Future<int> shareJoint(String scheduleId, String groupId);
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
  Future<List<Candidate>> candidates(String slotId, {String? groupId}) async =>
      _rows(
        await _client.rpc(
          'get_slot_candidates',
          params: {'p_slot': slotId, 'p_group': groupId},
        ),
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
  Future<void> addStakeholders(String scheduleId, List<String> groupIds) async {
    await _client.rpc(
      'add_joint_stakeholders',
      params: {'p_schedule': scheduleId, 'p_groups': groupIds},
    );
  }

  @override
  Future<void> removeStakeholder(String scheduleId, String groupId) async {
    await _client.rpc(
      'remove_joint_stakeholder',
      params: {'p_schedule': scheduleId, 'p_group': groupId},
    );
  }

  @override
  Future<String> enableJoint(String scheduleId) async =>
      await _client.rpc('enable_joint', params: {'p_schedule': scheduleId})
          as String;

  @override
  Future<void> setJointOptions(
    String scheduleId, {
    DateTime? expiresAt,
    required bool requireApproval,
  }) async {
    await _client.rpc(
      'set_joint_options',
      params: {
        'p_schedule': scheduleId,
        'p_expires_at': expiresAt?.toUtc().toIso8601String(),
        'p_require_approval': requireApproval,
      },
    );
  }

  @override
  Future<String> regenerateJointCode(String scheduleId) async =>
      await _client.rpc(
            'regenerate_joint_code',
            params: {'p_schedule': scheduleId},
          )
          as String;

  @override
  Future<JointPreview?> previewJoint(String code, String groupId) async {
    final data = await _client.rpc(
      'preview_joint_code',
      params: {'p_code': code, 'p_group': groupId},
    );
    return data == null
        ? null
        : JointPreview.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<JoinResult> joinJoint(String code, String groupId) async {
    final r =
        await _client.rpc(
              'join_joint',
              params: {'p_code': code, 'p_group': groupId},
            )
            as Map<String, dynamic>;
    return JoinResult(r['status'] as String, r['schedule_id'] as String?);
  }

  @override
  Future<void> decideJoin(
    String scheduleId,
    String groupId,
    bool approve,
  ) async {
    await _client.rpc(
      'decide_joint_join',
      params: {
        'p_schedule': scheduleId,
        'p_group': groupId,
        'p_approve': approve,
      },
    );
  }

  @override
  Future<void> leaveJoint(String scheduleId, String groupId) async {
    await _client.rpc(
      'leave_joint',
      params: {'p_schedule': scheduleId, 'p_group': groupId},
    );
  }

  @override
  Future<void> setGroupReady(
    String scheduleId,
    String groupId,
    bool ready,
  ) async {
    await _client.rpc(
      'set_group_ready',
      params: {'p_schedule': scheduleId, 'p_group': groupId, 'p_ready': ready},
    );
  }

  @override
  Future<int> finalizeJoint(String scheduleId) async {
    final r =
        await _client.rpc('finalize_joint', params: {'p_schedule': scheduleId})
            as Map<String, dynamic>;
    return (r['unfilled'] as num).toInt();
  }

  @override
  Future<void> reopenJoint(String scheduleId) async {
    await _client.rpc('reopen_joint', params: {'p_schedule': scheduleId});
  }

  @override
  Future<int> shareJoint(String scheduleId, String groupId) async {
    final r =
        await _client.rpc(
              'share_joint',
              params: {'p_schedule': scheduleId, 'p_group': groupId},
            )
            as Map<String, dynamic>;
    return (r['people_notified'] as num).toInt();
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
