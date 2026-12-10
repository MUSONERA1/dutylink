import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/offline.dart';
import '../../core/supabase_providers.dart';
import '../duties/routine.dart';
import 'my_duties_models.dart';

/// What a person sees about their own work: duties across all groups, reminders and
/// notifications. Everything is computed by the database.
abstract class MyDutiesApi {
  Future<List<MyDuty>> myDuties(DateTime from, DateTime to);
  Future<ReminderSettings> reminderSettings();
  Future<void> setReminderSettings(ReminderSettings settings);
  Future<List<AppNotification>> notifications();
  Future<void> markRead(List<String>? ids);

  /// Deletes my notifications: those given, or all of them (null).
  Future<void> deleteNotifications(List<String>? ids);
  Future<PreShareCheck> preShareCheck(String scheduleId);
  Future<void> shareSchedule(String scheduleId);
}

class SupabaseMyDutiesApi implements MyDutiesApi {
  SupabaseMyDutiesApi(this._client, [this._cache]);

  final SupabaseClient _client;

  /// Keeps the last answer so My Duties still opens without a network.
  final CachingRpc? _cache;

  List<Map<String, dynamic>> _rows(dynamic data) =>
      (data as List).cast<Map<String, dynamic>>();

  @override
  Future<List<MyDuty>> myDuties(DateTime from, DateTime to) async {
    final params = {'p_from': isoDay(from), 'p_to': isoDay(to)};
    final cache = _cache;
    return _rows(
      cache != null
          ? await cache.call(
              'my_duties:${params['p_from']}:${params['p_to']}',
              'my_duties',
              params: params,
            )
          : await _client.rpc('my_duties', params: params),
    ).map(MyDuty.fromJson).toList();
  }

  @override
  Future<ReminderSettings> reminderSettings() async =>
      ReminderSettings.fromJson(
        await _client.rpc('get_reminder_settings') as Map<String, dynamic>,
      );

  @override
  Future<void> setReminderSettings(ReminderSettings s) async {
    await _client.rpc(
      'set_reminder_settings',
      params: {
        'p_evening_enabled': s.eveningEnabled,
        'p_evening_hour': s.eveningHour,
        'p_hour_before_enabled': s.hourBeforeEnabled,
      },
    );
  }

  @override
  Future<List<AppNotification>> notifications() async => _rows(
    await _client
        .from('notifications')
        .select()
        .order('created_at', ascending: false)
        .limit(100),
  ).map(AppNotification.fromJson).toList();

  @override
  Future<void> deleteNotifications(List<String>? ids) async {
    await _client.rpc('delete_my_notifications', params: {'p_ids': ids});
  }

  @override
  Future<void> markRead(List<String>? ids) async {
    await _client.rpc('mark_notifications_read', params: {'p_ids': ids});
  }

  @override
  Future<PreShareCheck> preShareCheck(String scheduleId) async =>
      PreShareCheck.fromJson(
        await _client.rpc('pre_share_check', params: {'p_schedule': scheduleId})
            as Map<String, dynamic>,
      );

  @override
  Future<void> shareSchedule(String scheduleId) async {
    await _client.rpc('share_schedule', params: {'p_schedule': scheduleId});
  }
}

final myDutiesApiProvider = Provider<MyDutiesApi>(
  (ref) => SupabaseMyDutiesApi(
    ref.watch(supabaseClientProvider),
    ref.watch(cachingRpcProvider),
  ),
);

/// The current time; tests replace it with a fixed one.
final nowProvider = Provider<DateTime>((ref) => DateTime.now());

/// My duties between two days; the key is two ISO dates.
final myDutiesProvider = FutureProvider.autoDispose
    .family<List<MyDuty>, ({String from, String to})>(
      (ref, range) => ref
          .watch(myDutiesApiProvider)
          .myDuties(parseDay(range.from), parseDay(range.to)),
    );

final reminderSettingsProvider = FutureProvider.autoDispose<ReminderSettings>(
  (ref) => ref.watch(myDutiesApiProvider).reminderSettings(),
);

final notificationsProvider = FutureProvider.autoDispose<List<AppNotification>>(
  (ref) => ref.watch(myDutiesApiProvider).notifications(),
);
