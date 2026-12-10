import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_providers.dart';
import '../duties/routine.dart';
import '../../core/pictures.dart';

/// One answer of a request, with its question as it was when the request was sent.
class FormAnswer {
  const FormAnswer({
    required this.label,
    required this.type,
    required this.value,
  });

  factory FormAnswer.fromJson(Map<String, dynamic> j) => FormAnswer(
    label: (j['label'] as String?) ?? '',
    type: (j['type'] as String?) ?? 'TEXT',
    value: (j['value'] as String?) ?? '',
  );

  final String label;

  /// TEXT, LONG_TEXT, NUMBER, DATE, YES_NO, CHOICE or PHOTO (a path in the private bucket).
  final String type;
  final String value;
}

/// A message from whoever confirms a request, read by the member under it.
class RequestFeedback {
  const RequestFeedback({required this.name, required this.body, this.at});

  factory RequestFeedback.fromJson(Map<String, dynamic> j) => RequestFeedback(
    name: (j['name'] as String?) ?? '',
    body: (j['body'] as String?) ?? '',
    at: j['at'] == null ? null : DateTime.parse(j['at'] as String).toLocal(),
  );

  final String name;
  final String body;
  final DateTime? at;
}

/// A request sent with one of the group's forms (or, before phase 52, as sick or a break).
class AvailabilityRequest {
  const AvailabilityRequest({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.kind,
    this.startsOn,
    this.endsOn,
    required this.status,
    this.rankTitle,
    this.note,
    this.medicalPath,
    this.decisionComment,
    this.decidedByName,
    this.backRequested = false,
    this.typeName,
    this.answers = const [],
    this.typeId,
    this.receivedAt,
    this.feedback = const [],
    this.userPhoto,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String displayName;
  final String? rankTitle;

  /// SICK, BREAK or OTHER (a kind the admin made, named [typeName]).
  final String kind;
  final String? typeName;

  /// Null for a form that asks for no days.
  final DateTime? startsOn;
  final DateTime? endsOn;
  final String? note;
  final String? medicalPath;

  /// PENDING, APPROVED, REJECTED, CANCELLED or ENDED.
  final String status;
  final String? decisionComment;
  final String? decidedByName;
  final bool backRequested;
  final List<FormAnswer> answers;
  final String? typeId;

  /// When somebody who confirms marked it "received" (it still waits for an answer).
  final DateTime? receivedAt;
  final List<RequestFeedback> feedback;
  final String? userPhoto;
  final DateTime? createdAt;

  bool get pending => status == 'PENDING';
  bool get received => pending && receivedAt != null;
  bool get hasDays => startsOn != null && endsOn != null;

  factory AvailabilityRequest.fromJson(Map<String, dynamic> j) =>
      AvailabilityRequest(
        id: j['id'] as String,
        userId: j['user_id'] as String,
        displayName: (j['display_name'] as String?) ?? '',
        rankTitle: j['rank_title'] as String?,
        kind: j['kind'] as String,
        startsOn: j['starts_on'] == null
            ? null
            : parseDay(j['starts_on'] as String),
        endsOn: j['ends_on'] == null ? null : parseDay(j['ends_on'] as String),
        note: j['note'] as String?,
        medicalPath: j['medical_path'] as String?,
        status: j['status'] as String,
        decisionComment: j['decision_comment'] as String?,
        decidedByName: j['decided_by_name'] as String?,
        backRequested: j['back_requested_at'] != null,
        typeName: j['type_name'] as String?,
        answers: ((j['answers'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map(FormAnswer.fromJson)
            .toList(),
        typeId: j['type_id'] as String?,
        receivedAt: j['received_at'] == null
            ? null
            : DateTime.parse(j['received_at'] as String).toLocal(),
        feedback: ((j['feedback'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map(RequestFeedback.fromJson)
            .toList(),
        userPhoto: j['user_photo'] as String?,
        createdAt: j['created_at'] == null
            ? null
            : DateTime.parse(j['created_at'] as String).toLocal(),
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
  Future<void> cancel(String requestId);
  Future<void> iAmBack(String requestId);
  Future<void> decide(
    String requestId, {
    required bool approve,
    String? comment,
  });
  Future<void> end(String requestId, {String? comment});

  /// "Received": the member sees it arrived and waits for an answer.
  Future<void> markReceived(String requestId);

  /// A message to the member about their request.
  Future<void> sendFeedback(String requestId, String body);
  Future<String> uploadMedical(String groupId, String userId, Uint8List bytes);

  /// A file attached to a request (PDF, Word, Excel, text, picture), kept under its name.
  Future<String> uploadAttachment(
    String groupId,
    String userId,
    Uint8List bytes,
    String fileName,
  );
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
  Future<void> markReceived(String requestId) async {
    await _client.rpc(
      'mark_request_received',
      params: {'p_request': requestId},
    );
  }

  @override
  Future<void> sendFeedback(String requestId, String body) async {
    await _client.rpc(
      'send_request_feedback',
      params: {'p_request': requestId, 'p_body': body},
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
  Future<String> uploadAttachment(
    String groupId,
    String userId,
    Uint8List bytes,
    String fileName,
  ) async {
    final safe = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path =
        '$groupId/$userId/${DateTime.now().millisecondsSinceEpoch}-$safe';
    await _client.storage
        .from('medical-notes')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: attachmentType(fileName)),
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
      return PictureStore.instance.offlineUrl('medical-notes', path);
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

/// The media type of an attached file, from its name.
String attachmentType(String fileName) => switch (fileName
    .split('.')
    .last
    .toLowerCase()) {
  'pdf' => 'application/pdf',
  'doc' => 'application/msword',
  'docx' =>
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'xls' => 'application/vnd.ms-excel',
  'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'png' => 'image/png',
  'webp' => 'image/webp',
  'jpg' || 'jpeg' => 'image/jpeg',
  _ => 'text/plain',
};

/// The name a person gave an attached file (the stored path starts with a time).
String attachmentName(String path) {
  final last = path.split('/').last;
  final dash = last.indexOf('-');
  return dash > 0 ? last.substring(dash + 1) : last;
}
