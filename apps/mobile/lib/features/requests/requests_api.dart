import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import '../duties/routine.dart';

/// A request to be marked sick or to take a break.
class AvailabilityRequest {
  const AvailabilityRequest({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.kind,
    required this.startsOn,
    required this.endsOn,
    required this.status,
    this.rankTitle,
    this.note,
    this.medicalPath,
    this.decisionComment,
    this.decidedByName,
    this.backRequested = false,
    this.typeName,
  });

  final String id;
  final String userId;
  final String displayName;
  final String? rankTitle;

  /// SICK, BREAK or OTHER (a kind the admin made, named [typeName]).
  final String kind;
  final String? typeName;
  final DateTime startsOn;
  final DateTime endsOn;
  final String? note;
  final String? medicalPath;

  /// PENDING, APPROVED, REJECTED, CANCELLED or ENDED.
  final String status;
  final String? decisionComment;
  final String? decidedByName;
  final bool backRequested;

  bool get isSick => kind == 'SICK';
  bool get pending => status == 'PENDING';

  factory AvailabilityRequest.fromJson(Map<String, dynamic> j) =>
      AvailabilityRequest(
        id: j['id'] as String,
        userId: j['user_id'] as String,
        displayName: (j['display_name'] as String?) ?? '',
        rankTitle: j['rank_title'] as String?,
        kind: j['kind'] as String,
        startsOn: parseDay(j['starts_on'] as String),
        endsOn: parseDay(j['ends_on'] as String),
        note: j['note'] as String?,
        medicalPath: j['medical_path'] as String?,
        status: j['status'] as String,
        decisionComment: j['decision_comment'] as String?,
        decidedByName: j['decided_by_name'] as String?,
        backRequested: j['back_requested_at'] != null,
        typeName: j['type_name'] as String?,
      );
}

/// Where I stand today in a group.
class MyStatus {
  const MyStatus({
    this.status = 'NORMAL',
    this.requestId,
    this.startsOn,
    this.endsOn,
    this.backRequested = false,
    this.pendingRequestId,
    this.typeName,
  });

  /// NORMAL, SICK, BREAK or OTHER (a kind the admin made, named [typeName]).
  final String status;
  final String? typeName;
  final String? requestId;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final bool backRequested;
  final String? pendingRequestId;

  bool get isNormal => status == 'NORMAL';

  factory MyStatus.fromJson(Map<String, dynamic> j) => MyStatus(
    status: j['status'] as String,
    requestId: j['request_id'] as String?,
    startsOn: j['starts_on'] == null
        ? null
        : parseDay(j['starts_on'] as String),
    endsOn: j['ends_on'] == null ? null : parseDay(j['ends_on'] as String),
    backRequested: (j['back_requested'] as bool?) ?? false,
    pendingRequestId: j['pending_request_id'] as String?,
    typeName: j['type_name'] as String?,
  );
}

abstract class RequestsApi {
  Future<MyStatus> myStatus(String groupId);
  Future<List<AvailabilityRequest>> list(String groupId, {required bool inbox});
  Future<int> pendingCount(String groupId);
  Future<String> create(
    String groupId, {
    required String kind,
    required DateTime from,
    required DateTime to,
    String? note,
    String? medicalPath,
  });
  Future<void> cancel(String requestId);
  Future<void> iAmBack(String requestId);
  Future<void> decide(
    String requestId, {
    required bool approve,
    String? comment,
  });
  Future<void> end(String requestId, {String? comment});
  Future<String> uploadMedical(String groupId, String userId, Uint8List bytes);
  Future<String?> medicalUrl(String path);
}

class SupabaseRequestsApi implements RequestsApi {
  SupabaseRequestsApi(this._client);

  final SupabaseClient _client;

  @override
  Future<MyStatus> myStatus(String groupId) async => MyStatus.fromJson(
    await _client.rpc('my_status', params: {'p_group': groupId})
        as Map<String, dynamic>,
  );

  @override
  Future<List<AvailabilityRequest>> list(
    String groupId, {
    required bool inbox,
  }) async =>
      ((await _client.rpc(
                'list_availability_requests',
                params: {
                  'p_group': groupId,
                  'p_scope': inbox ? 'inbox' : 'mine',
                },
              ))
              as List)
          .cast<Map<String, dynamic>>()
          .map(AvailabilityRequest.fromJson)
          .toList();

  @override
  Future<int> pendingCount(String groupId) async =>
      (await _client.rpc('pending_request_count', params: {'p_group': groupId})
              as num)
          .toInt();

  @override
  Future<String> create(
    String groupId, {
    required String kind,
    required DateTime from,
    required DateTime to,
    String? note,
    String? medicalPath,
  }) async =>
      await _client.rpc(
            'create_availability_request',
            params: {
              'p_group': groupId,
              'p_kind': kind,
              'p_starts_on': isoDay(from),
              'p_ends_on': isoDay(to),
              'p_note': note,
              'p_medical_path': medicalPath,
            },
          )
          as String;

  @override
  Future<void> cancel(String requestId) async {
    await _client.rpc(
      'cancel_availability_request',
      params: {'p_request': requestId},
    );
  }

  @override
  Future<void> iAmBack(String requestId) async {
    await _client.rpc('i_am_back', params: {'p_request': requestId});
  }

  @override
  Future<void> decide(
    String requestId, {
    required bool approve,
    String? comment,
  }) async {
    await _client.rpc(
      'decide_availability_request',
      params: {
        'p_request': requestId,
        'p_approve': approve,
        'p_comment': comment,
      },
    );
  }

  @override
  Future<void> end(String requestId, {String? comment}) async {
    await _client.rpc(
      'end_availability_request',
      params: {'p_request': requestId, 'p_comment': comment},
    );
  }

  @override
  Future<String> uploadMedical(
    String groupId,
    String userId,
    Uint8List bytes,
  ) async {
    final path =
        '$groupId/$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _client.storage
        .from('medical-notes')
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return path;
  }

  @override
  Future<String?> medicalUrl(String path) async {
    try {
      return await _client.storage
          .from('medical-notes')
          .createSignedUrl(path, 300);
    } catch (_) {
      return null;
    }
  }
}

final requestsApiProvider = Provider<RequestsApi>(
  (ref) => SupabaseRequestsApi(ref.watch(supabaseClientProvider)),
);

final myStatusProvider = FutureProvider.autoDispose.family<MyStatus, String>(
  (ref, groupId) => ref.watch(requestsApiProvider).myStatus(groupId),
);

final myRequestsProvider = FutureProvider.autoDispose
    .family<List<AvailabilityRequest>, String>(
      (ref, groupId) =>
          ref.watch(requestsApiProvider).list(groupId, inbox: false),
    );

final requestsInboxProvider = FutureProvider.autoDispose
    .family<List<AvailabilityRequest>, String>(
      (ref, groupId) =>
          ref.watch(requestsApiProvider).list(groupId, inbox: true),
    );

final pendingRequestCountProvider = FutureProvider.autoDispose
    .family<int, String>(
      (ref, groupId) => ref.watch(requestsApiProvider).pendingCount(groupId),
    );
