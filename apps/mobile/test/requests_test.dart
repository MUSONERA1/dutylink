import 'dart:typed_data';

import 'package:dutylink/features/groups/group_info_screen.dart';
import 'package:dutylink/features/myduties/my_duties_api.dart';
import 'package:dutylink/features/myduties/my_duties_models.dart';
import 'package:dutylink/features/myduties/notifications_screen.dart';
import 'package:dutylink/features/profile/profile.dart';
import 'package:dutylink/features/requests/my_status_screen.dart';
import 'package:dutylink/features/requests/requests_api.dart';
import 'package:dutylink/features/requests/requests_inbox_screen.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'groups_test_helpers.dart';

class FakeRequestsApi implements RequestsApi {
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
  Future<String> create(
    String groupId, {
    required String kind,
    required DateTime from,
    required DateTime to,
    String? note,
    String? medicalPath,
  }) async {
    calls.add(
      'create:$kind:${from.toIso8601String().substring(0, 10)}:${to.toIso8601String().substring(0, 10)}:${note ?? ''}:${medicalPath ?? ''}',
    );
    return 'new';
  }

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
    myDutiesApiProvider.overrideWithValue(_NoNotes()),
    profileProvider.overrideWith(
      (ref) async =>
          Profile(id: 'me', phoneE164: '+250788000001', displayName: 'Me'),
    ),
  ],
);

class _NoNotes implements MyDutiesApi {
  @override
  Future<List<AppNotification>> notifications() async => [];
  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  group('My status', () {
    testWidgets(
      'normal: buttons to say sick or ask for a break, no "I am back"',
      (tester) async {
        await pumpRequests(
          tester,
          const MyStatusScreen(groupId: 'g1'),
          FakeRequestsApi(),
        );
        expect(
          (tester.widget(find.byKey(const Key('current-status'))) as Text).data,
          'Normal',
        );
        expect(find.byKey(const Key('im-sick')), findsOneWidget);
        expect(find.byKey(const Key('request-break')), findsOneWidget);
        expect(find.byKey(const Key('im-back')), findsNothing);
        expect(find.text('No requests yet.'), findsOneWidget);
      },
    );

    testWidgets('ask for a break: pick the dates, give a reason, send', (
      tester,
    ) async {
      final api = FakeRequestsApi();
      await pumpRequests(tester, const MyStatusScreen(groupId: 'g1'), api);
      await tester.tap(find.byKey(const Key('request-break')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('request-note')),
        'Family event',
      );
      await tester.tap(find.byKey(const Key('request-send')));
      await tester.pumpAndSettle();
      expect(api.calls.single, startsWith('create:BREAK:'));
      expect(api.calls.single, endsWith(':Family event:'));
      expect(find.text('Request sent to the leaders.'), findsOneWidget);
    });

    testWidgets('sickness can carry a photo of a medical note', (tester) async {
      final api = FakeRequestsApi();
      await pumpRequests(tester, const MyStatusScreen(groupId: 'g1'), api);
      await tester.tap(find.byKey(const Key('im-sick')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('request-photo')), findsOneWidget);
      await tester.tap(find.byKey(const Key('request-send')));
      await tester.pumpAndSettle();
      expect(api.calls.single, startsWith('create:SICK:'));
    });

    testWidgets('a break has no photo button', (tester) async {
      await pumpRequests(
        tester,
        const MyStatusScreen(groupId: 'g1'),
        FakeRequestsApi(),
      );
      await tester.tap(find.byKey(const Key('request-break')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('request-photo')), findsNothing);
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
        expect(find.textContaining('Approved · Get well'), findsOneWidget);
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
      await tester.tap(find.byKey(const Key('request-break')));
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

    testWidgets('approve with a comment', (tester) async {
      final api = FakeRequestsApi()
        ..inbox = [req('a', 'Dave', 'BREAK', 'PENDING', note: 'Family event')];
      await pumpRequests(tester, const RequestsInboxScreen(groupId: 'g1'), api);
      await tester.tap(find.byKey(const Key('inbox-a')));
      await tester.pumpAndSettle();
      expect(find.text('Family event'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('decision-comment')),
        'Enjoy',
      );
      await tester.tap(find.byKey(const Key('approve')));
      await tester.pumpAndSettle();
      expect(api.calls, ['decide:a:true:Enjoy']);
    });

    testWidgets('reject without a comment; a medical note is mentioned', (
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
      expect(api.calls, ['decide:a:false:']);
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
    testWidgets(
      'every member has My status; handlers get the Requests tile with a number',
      (tester) async {
        final api = FakeRequestsApi()..pending = 3;
        await pumpRequests(
          tester,
          const GroupInfoScreen(groupId: 'g1'),
          api,
          groups: FakeGroupsApi()
            ..groups = [makeGroup(id: 'g1', name: 'Station A', isAdmin: true)]
            ..memberList = [member('me', 'Me', isAdmin: true)],
        );
        expect(find.text('My status'), findsOneWidget);
        expect(find.text('Requests'), findsOneWidget);
        expect(find.text('3'), findsWidgets);
      },
    );

    testWidgets('a plain member sees My status but not Requests', (
      tester,
    ) async {
      await pumpRequests(
        tester,
        const GroupInfoScreen(groupId: 'g1'),
        FakeRequestsApi(),
        groups: FakeGroupsApi()
          ..permissions = {}
          ..groups = [makeGroup(id: 'g1', name: 'Station A', isAdmin: false)]
          ..memberList = [member('me', 'Me')],
      );
      expect(find.text('My status'), findsOneWidget);
      expect(find.text('Requests'), findsNothing);
    });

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

class _Failing extends FakeRequestsApi {
  @override
  Future<String> create(
    String groupId, {
    required String kind,
    required DateTime from,
    required DateTime to,
    String? note,
    String? medicalPath,
  }) async => throw Exception('boom');
}
