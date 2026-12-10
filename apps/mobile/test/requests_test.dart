import 'dart:typed_data';

import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/features/myduties/my_duties_models.dart';
import 'package:dutylink/features/myduties/notifications_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/requests/my_status_screen.dart';
import 'package:dutylink/features/requests/request_types.dart';
import 'package:dutylink/features/requests/requests_api.dart';
import 'package:dutylink/features/requests/requests_inbox_screen.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';

class FakeRequestsApi implements RequestsApi {
  @override
  Future<String> uploadAttachment(
    String groupId,
    String userId,
    Uint8List bytes,
    String fileName,
  ) async {
    calls.add('attach:$fileName');
    return '$groupId/$userId/1-$fileName';
  }

  MyStatus status = const MyStatus();
  List<AvailabilityRequest> mine = [];
  List<AvailabilityRequest> inbox = [];
  int pending = 0;
  final calls = <String>[];

  @override
  Future<MyStatus> myStatus(String groupId) async => status;

  @override
  Future<List<AvailabilityRequest>> list(
    String groupId, {
    required bool inbox,
  }) async => inbox ? this.inbox : mine;

  @override
  Future<int> pendingCount(String groupId) async => pending;

  @override
  Future<void> cancel(String requestId) async => calls.add('cancel:$requestId');

  @override
  Future<void> iAmBack(String requestId) async {
    calls.add('back:$requestId');
    status = MyStatus(
      status: status.status,
      requestId: status.requestId,
      endsOn: status.endsOn,
      backRequested: true,
    );
  }

  @override
  Future<void> decide(
    String requestId, {
    required bool approve,
    String? comment,
  }) async => calls.add('decide:$requestId:$approve:${comment ?? ''}');

  @override
  Future<void> end(String requestId, {String? comment}) async =>
      calls.add('end:$requestId');

  @override
  Future<void> markReceived(String requestId) async =>
      calls.add('received:$requestId');

  @override
  Future<void> sendFeedback(String requestId, String body) async =>
      calls.add('feedback:$requestId:$body');

  @override
  Future<String> uploadMedical(
    String groupId,
    String userId,
    Uint8List bytes,
  ) async {
    calls.add('upload');
    return '$groupId/$userId/n.jpg';
  }

  @override
  Future<String?> medicalUrl(String path) async => null;
}

AvailabilityRequest req(
  String id,
  String name,
  String kind,
  String status, {
  String? note,
  String? medical,
  String? comment,
  bool back = false,
}) => AvailabilityRequest(
  id: id,
  userId: 'u-$id',
  displayName: name,
  kind: kind,
  startsOn: DateTime.utc(2026, 11, 25),
  endsOn: DateTime.utc(2026, 11, 27),
  status: status,
  note: note,
  medicalPath: medical,
  decisionComment: comment,
  backRequested: back,
);

Future<void> pumpRequests(
  WidgetTester tester,
  Widget screen,
  FakeRequestsApi api, {
  FakeGroupsApi? groups,
}) => pumpScreen(
  tester,
  screen,
  api: groups ?? FakeGroupsApi(),
  overrides: [
    requestsApiProvider.overrideWithValue(api),
    requestTypesApiProvider.overrideWithValue(_SickAndBreak(api)),
    myDutiesApiProvider.overrideWithValue(_NoNotes()),
    profileProvider.overrideWith(
      (ref) async =>
          Profile(id: 'me', phoneE164: '+250788000001', displayName: 'Me'),
    ),
  ],
);

/// A group whose admin made two forms, "Sick" (with a photo of the medical note) and "Break".
class _SickAndBreak implements RequestTypesApi {
  _SickAndBreak(this.requests);

  final FakeRequestsApi requests;

  @override
  Future<List<RequestType>> types(String groupId) async => const [
    RequestType(
      id: 't-sick',
      name: 'Sick',
      kind: 'OTHER',
      makesUnavailable: true,
      active: true,
      fields: [FormQuestion(id: 'note', label: 'Medical note', type: 'PHOTO')],
    ),
    RequestType(
      id: 't-break',
      name: 'Break',
      kind: 'OTHER',
      makesUnavailable: true,
      active: true,
    ),
  ];

  @override
  Future<String> send(
    String typeId, {
    DateTime? from,
    DateTime? to,
    String? note,
    Map<String, Object> answers = const {},
  }) async {
    if (requests is _Failing) throw Exception('refused');
    requests.calls.add(
      'send:$typeId:${from?.toIso8601String().substring(0, 10)}:${to?.toIso8601String().substring(0, 10)}:${note ?? ''}',
    );
    return 'new';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoNotes implements MyDutiesApi {
  @override
  Future<List<AppNotification>> notifications() async => [];
  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  group('My status', () {
    testWidgets('normal: the forms of the group, no "I am back"', (
      tester,
    ) async {
      await pumpRequests(
        tester,
        const MyStatusScreen(groupId: 'g1'),
        FakeRequestsApi(),
      );
      expect(
        (tester.widget(find.byKey(const Key('current-status'))) as Text).data,
        'Normal',
      );
      expect(find.byKey(const Key('request-kind-Sick')), findsOneWidget);
      expect(find.byKey(const Key('request-kind-Break')), findsOneWidget);
      expect(find.byKey(const Key('im-back')), findsNothing);
      expect(find.text('No requests yet.'), findsOneWidget);
    });

    testWidgets('ask for a break: pick the dates, give a reason, send', (
      tester,
    ) async {
      final api = FakeRequestsApi();
      await pumpRequests(tester, const MyStatusScreen(groupId: 'g1'), api);
      await tester.tap(find.byKey(const Key('request-kind-Break')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('request-note')),
        'Family event',
      );
      await tester.tap(find.byKey(const Key('request-send')));
      await tester.pumpAndSettle();
      expect(api.calls.single, startsWith('send:t-break:'));
      expect(api.calls.single, endsWith(':Family event'));
      expect(find.text('Request sent to the leaders.'), findsOneWidget);
    });

    testWidgets('a form with a photo question offers a photo', (tester) async {
      final api = FakeRequestsApi();
      await pumpRequests(tester, const MyStatusScreen(groupId: 'g1'), api);
      await tester.tap(find.byKey(const Key('request-kind-Sick')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('answer-note')), findsOneWidget);
      await tester.tap(find.byKey(const Key('request-send')));
      await tester.pumpAndSettle();
      expect(api.calls.single, startsWith('send:t-sick:'));
    });

    testWidgets('a form without one has no photo button', (tester) async {
      await pumpRequests(
        tester,
        const MyStatusScreen(groupId: 'g1'),
        FakeRequestsApi(),
      );
      await tester.tap(find.byKey(const Key('request-kind-Break')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('answer-note')), findsNothing);
    });

    testWidgets(
      'while sick: the end date and "I am back"; after asking it waits for a leader',
      (tester) async {
        final api = FakeRequestsApi()
          ..status = MyStatus(
            status: 'SICK',
            requestId: 'r1',
            startsOn: DateTime.utc(2026, 11, 25),
            endsOn: DateTime.utc(2026, 11, 27),
          )
          ..mine = [req('r1', 'Me', 'SICK', 'APPROVED', comment: 'Get well')];
        await pumpRequests(tester, const MyStatusScreen(groupId: 'g1'), api);
        expect(
          (tester.widget(find.byKey(const Key('current-status'))) as Text).data,
          'Sick',
        );
        expect(find.text('Until Nov 27'), findsOneWidget);
        expect(find.textContaining('Confirmed · Get well'), findsOneWidget);
        await tester.tap(find.byKey(const Key('im-back')));
        await tester.pumpAndSettle();
        expect(api.calls, ['back:r1']);
        expect(find.byKey(const Key('back-waiting')), findsOneWidget);
        expect(find.byKey(const Key('im-back')), findsNothing);
      },
    );

    testWidgets('a waiting request can be cancelled', (tester) async {
      final api = FakeRequestsApi()
        ..status = const MyStatus(pendingRequestId: 'r2')
        ..mine = [req('r2', 'Me', 'BREAK', 'PENDING')];
      await pumpRequests(tester, const MyStatusScreen(groupId: 'g1'), api);
      expect(find.byKey(const Key('request-waiting')), findsOneWidget);
      await tester.tap(find.byKey(const Key('cancel-r2')));
      await tester.pumpAndSettle();
      expect(api.calls, ['cancel:r2']);
    });

    testWidgets('a refusal of the server is shown', (tester) async {
      final api = _Failing();
      await pumpRequests(tester, const MyStatusScreen(groupId: 'g1'), api);
      await tester.tap(find.byKey(const Key('request-kind-Break')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('request-send')));
      await tester.pumpAndSettle();
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
    });
  });

  group('requests inbox', () {
    testWidgets('waiting requests first, decided ones on the second tab', (
      tester,
    ) async {
      final api = FakeRequestsApi()
        ..inbox = [
          req('a', 'Dave', 'BREAK', 'PENDING', note: 'Family event'),
          req('b', 'Erin', 'SICK', 'APPROVED', back: true),
          req('c', 'Frank', 'BREAK', 'REJECTED', comment: 'Short of people'),
        ];
      await pumpRequests(tester, const RequestsInboxScreen(groupId: 'g1'), api);
      expect(find.byKey(const Key('inbox-a')), findsOneWidget);
      expect(
        find.byKey(const Key('inbox-b')),
        findsOneWidget,
      ); // approved but says they are back
      expect(find.textContaining('says they are back'), findsOneWidget);
      expect(find.byKey(const Key('inbox-c')), findsNothing);
      await tester.tap(find.text('Decided'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('inbox-c')), findsOneWidget);
    });

    testWidgets('confirm through a window', (tester) async {
      final api = FakeRequestsApi()
        ..inbox = [req('a', 'Dave', 'BREAK', 'PENDING', note: 'Family event')];
      await pumpRequests(tester, const RequestsInboxScreen(groupId: 'g1'), api);
      await tester.tap(find.byKey(const Key('inbox-a')));
      await tester.pumpAndSettle();
      expect(find.text('Family event'), findsOneWidget);
      await tester.tap(find.byKey(const Key('approve')));
      await tester.pumpAndSettle();
      expect(find.text('Confirm this request?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-ok')));
      await tester.pumpAndSettle();
      expect(api.calls, ['decide:a:true:']);
    });

    testWidgets('reject needs a reason; a medical note is shown', (
      tester,
    ) async {
      final api = FakeRequestsApi()
        ..inbox = [req('a', 'Dave', 'SICK', 'PENDING', medical: 'g1/u/n.jpg')];
      await pumpRequests(tester, const RequestsInboxScreen(groupId: 'g1'), api);
      await tester.tap(find.byKey(const Key('inbox-a')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('detail-photo')), findsOneWidget);
      await tester.tap(find.byKey(const Key('reject')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reject-send')));
      await tester.pumpAndSettle();
      expect(find.text('Write something first.'), findsOneWidget);
      expect(api.calls, isEmpty);
      await tester.enterText(
        find.byKey(const Key('decision-comment')),
        'Short of people',
      );
      await tester.tap(find.byKey(const Key('reject-send')));
      await tester.pumpAndSettle();
      expect(api.calls, ['decide:a:false:Short of people']);
    });

    testWidgets('received, then received again writes feedback', (
      tester,
    ) async {
      final api = FakeRequestsApi()
        ..inbox = [req('a', 'Dave', 'BREAK', 'PENDING')];
      await pumpRequests(tester, const RequestsInboxScreen(groupId: 'g1'), api);
      await tester.tap(find.byKey(const Key('inbox-a')));
      await tester.pumpAndSettle();
      expect(find.text('Waiting'), findsWidgets);
      await tester.tap(find.byKey(const Key('received')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('received-ok')));
      await tester.pumpAndSettle();
      expect(api.calls, ['received:a']);
      expect(find.text('Marked as received.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('feedback')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('feedback-text')),
        'Bring the paper',
      );
      await tester.tap(find.byKey(const Key('feedback-send')));
      await tester.pumpAndSettle();
      expect(api.calls.last, 'feedback:a:Bring the paper');
    });

    testWidgets('a decided request can still get feedback, not a decision', (
      tester,
    ) async {
      final api = FakeRequestsApi()
        ..inbox = [req('c', 'Frank', 'BREAK', 'REJECTED', comment: 'No')];
      await pumpRequests(tester, const RequestsInboxScreen(groupId: 'g1'), api);
      await tester.tap(find.text('Decided'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('inbox-c')));
      await tester.pumpAndSettle();
      expect(find.text('Rejected: No'), findsOneWidget);
      await tester.tap(find.byKey(const Key('approve')));
      await tester.pumpAndSettle();
      expect(find.text('Confirm this request?'), findsNothing);
      await tester.tap(find.byKey(const Key('feedback')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('feedback-text')), findsOneWidget);
    });

    testWidgets('confirm that somebody is back, or end a running status now', (
      tester,
    ) async {
      final api = FakeRequestsApi()
        ..inbox = [req('b', 'Erin', 'SICK', 'APPROVED', back: true)];
      await pumpRequests(tester, const RequestsInboxScreen(groupId: 'g1'), api);
      await tester.tap(find.byKey(const Key('inbox-b')));
      await tester.pumpAndSettle();
      expect(find.text('Confirm they are back'), findsOneWidget);
      await tester.tap(find.byKey(const Key('end-status')));
      await tester.pumpAndSettle();
      expect(api.calls, ['end:b']);
    });

    testWidgets('empty inbox says so', (tester) async {
      await pumpRequests(
        tester,
        const RequestsInboxScreen(groupId: 'g1'),
        FakeRequestsApi(),
      );
      expect(find.text('No requests are waiting.'), findsOneWidget);
    });
  });

  group('dashboard and notifications', () {
    test('notification sentences', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      AppNotification n(String type, Map<String, dynamic> payload) =>
          AppNotification(
            id: '1',
            type: type,
            payload: payload,
            createdAt: DateTime.utc(2026, 11, 25),
          );
      expect(
        notificationText(
          l10n,
          n('request_new', {'name': 'Dave', 'kind': 'BREAK'}),
        ),
        'Dave asks for On a break.',
      );
      expect(
        notificationText(
          l10n,
          n('request_decided', {'approved': true, 'comment': 'Enjoy'}),
        ),
        'Your request was approved. "Enjoy"',
      );
      expect(
        notificationText(l10n, n('request_decided', {'approved': false})),
        'Your request was rejected.',
      );
      expect(
        notificationText(l10n, n('request_back', {'name': 'Erin'})),
        'Erin says they are back at work.',
      );
      expect(
        notificationText(l10n, n('request_ended', {})),
        'Your status is back to normal.',
      );
    });
  });
}

/// The server refuses every request (see [_SickAndBreak.send]).
class _Failing extends FakeRequestsApi {}
