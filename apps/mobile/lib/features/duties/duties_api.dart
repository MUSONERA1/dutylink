import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import 'duties_models.dart';
import 'routine.dart';

/// Duties, posts and shifts are saved templates: created once, reused by every schedule.
/// The database decides who may change them (MANAGE_DUTIES).
abstract class DutiesApi {
  Future<List<DutyView>> dutyTree(String groupId);

  Future<String> createDuty(
    String groupId, {
    required String name,
    String? description,
    required String color,
    DateTime? start,
    DateTime? end,
  });
  Future<void> updateDuty(
    String dutyId, {
    required String name,
    String? description,
    required String color,
    DateTime? start,
    DateTime? end,
  });
  Future<void> setDutyEnabled(String dutyId, bool enabled);
  Future<void> deleteDuty(String dutyId);

  Future<String> createPost(
    String dutyId, {
    required String name,
    String? description,
    String? location,
    required String rrule,
    DateTime? startsOn,
    DateTime? endsOn,
    List<DateTime> exDates = const [],
    PostRestriction restriction = const PostRestriction(),
  });
  Future<void> updatePost(
    String postId, {
    required String name,
    String? description,
    String? location,
    required String rrule,
    DateTime? startsOn,
    DateTime? endsOn,
    List<DateTime> exDates = const [],
    PostRestriction restriction = const PostRestriction(),
  });
  Future<void> setPostEnabled(String postId, bool enabled);
  Future<void> deletePost(String postId);

  Future<String> createShift(
    String postId, {
    required String name,
    required String start,
    required String end,
    required int manpower,
    String? rruleOverride,
  });
  Future<void> updateShift(
    String shiftId, {
    required String name,
    required String start,
    required String end,
    required int manpower,
    String? rruleOverride,
  });
  Future<void> setShiftManpower(String shiftId, int manpower);
  Future<void> deleteShift(String shiftId);
}

class SupabaseDutiesApi implements DutiesApi {
  SupabaseDutiesApi(this._client);

  final SupabaseClient _client;

  String? _day(DateTime? d) => d == null ? null : isoDay(d);

  @override
  Future<List<DutyView>> dutyTree(String groupId) async {
    final data = await _client.rpc(
      'get_duty_tree',
      params: {'p_group': groupId},
    );
    return (data as List)
        .cast<Map<String, dynamic>>()
        .map(DutyView.fromJson)
        .toList();
  }

  @override
  Future<String> createDuty(
    String groupId, {
    required String name,
    String? description,
    required String color,
    DateTime? start,
    DateTime? end,
  }) async =>
      await _client.rpc(
            'create_duty',
            params: {
              'p_group': groupId,
              'p_name': name,
              'p_description': description,
              'p_color': color,
              'p_start': _day(start),
              'p_end': _day(end),
            },
          )
          as String;

  @override
  Future<void> updateDuty(
    String dutyId, {
    required String name,
    String? description,
    required String color,
    DateTime? start,
    DateTime? end,
  }) async {
    await _client.rpc(
      'update_duty',
      params: {
        'p_duty': dutyId,
        'p_name': name,
        'p_description': description,
        'p_color': color,
        'p_start': _day(start),
        'p_end': _day(end),
      },
    );
  }

  @override
  Future<void> setDutyEnabled(String dutyId, bool enabled) async {
    await _client.rpc(
      'set_duty_enabled',
      params: {'p_duty': dutyId, 'p_enabled': enabled},
    );
  }

  @override
  Future<void> deleteDuty(String dutyId) async {
    await _client.rpc('delete_duty', params: {'p_duty': dutyId});
  }

  @override
  Future<String> createPost(
    String dutyId, {
    required String name,
    String? description,
    String? location,
    required String rrule,
    DateTime? startsOn,
    DateTime? endsOn,
    List<DateTime> exDates = const [],
    PostRestriction restriction = const PostRestriction(),
  }) async =>
      await _client.rpc(
            'create_post',
            params: {
              'p_duty': dutyId,
              'p_name': name,
              'p_description': description,
              'p_location': location,
              'p_rrule': rrule,
              'p_starts_on': _day(startsOn),
              'p_ends_on': _day(endsOn),
              'p_ex_dates': exDates.map(isoDay).toList(),
              'p_restriction': restriction.isEveryone
                  ? null
                  : restriction.toJson(),
            },
          )
          as String;

  @override
  Future<void> updatePost(
    String postId, {
    required String name,
    String? description,
    String? location,
    required String rrule,
    DateTime? startsOn,
    DateTime? endsOn,
    List<DateTime> exDates = const [],
    PostRestriction restriction = const PostRestriction(),
  }) async {
    await _client.rpc(
      'update_post',
      params: {
        'p_post': postId,
        'p_name': name,
        'p_description': description,
        'p_location': location,
        'p_rrule': rrule,
        'p_starts_on': _day(startsOn),
        'p_ends_on': _day(endsOn),
        'p_ex_dates': exDates.map(isoDay).toList(),
        'p_restriction': restriction.isEveryone ? null : restriction.toJson(),
      },
    );
  }

  @override
  Future<void> setPostEnabled(String postId, bool enabled) async {
    await _client.rpc(
      'set_post_enabled',
      params: {'p_post': postId, 'p_enabled': enabled},
    );
  }

  @override
  Future<void> deletePost(String postId) async {
    await _client.rpc('delete_post', params: {'p_post': postId});
  }

  @override
  Future<String> createShift(
    String postId, {
    required String name,
    required String start,
    required String end,
    required int manpower,
    String? rruleOverride,
  }) async =>
      await _client.rpc(
            'create_shift',
            params: {
              'p_post': postId,
              'p_name': name,
              'p_start': start,
              'p_end': end,
              'p_manpower': manpower,
              'p_rrule_override': rruleOverride,
            },
          )
          as String;

  @override
  Future<void> updateShift(
    String shiftId, {
    required String name,
    required String start,
    required String end,
    required int manpower,
    String? rruleOverride,
  }) async {
    await _client.rpc(
      'update_shift',
      params: {
        'p_shift': shiftId,
        'p_name': name,
        'p_start': start,
        'p_end': end,
        'p_manpower': manpower,
        'p_rrule_override': rruleOverride,
      },
    );
  }

  @override
  Future<void> setShiftManpower(String shiftId, int manpower) async {
    await _client.rpc(
      'set_shift_manpower',
      params: {'p_shift': shiftId, 'p_manpower': manpower},
    );
  }

  @override
  Future<void> deleteShift(String shiftId) async {
    await _client.rpc('delete_shift', params: {'p_shift': shiftId});
  }
}

final dutiesApiProvider = Provider<DutiesApi>(
  (ref) => SupabaseDutiesApi(ref.watch(supabaseClientProvider)),
);

final dutyTreeProvider = FutureProvider.autoDispose
    .family<List<DutyView>, String>(
      (ref, groupId) => ref.watch(dutiesApiProvider).dutyTree(groupId),
    );
