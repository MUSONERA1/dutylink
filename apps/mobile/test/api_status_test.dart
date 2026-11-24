import 'package:dutylink/features/health/api_status.dart';
import 'package:dutylink/features/health/health_providers.dart';
import 'package:dutylink/features/health/health_repository.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(HealthRepository repo) => ProviderScope(
  overrides: [healthRepositoryProvider.overrideWithValue(repo)],
  child: const MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: ApiStatus()),
  ),
);

void main() {
  testWidgets('shows "API connected" when health() succeeds', (tester) async {
    final repo = HealthRepository(
      () async => {
        'status': 'ok',
        'service': 's',
        'version': '1',
        'time': '2026-11-23T18:53:01.171Z',
      },
    );
    await tester.pumpWidget(_host(repo));
    expect(find.text('Checking API…'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('API connected'), findsOneWidget);
  });

  testWidgets('shows "API unreachable" and the reason when health() fails', (
    tester,
  ) async {
    final repo = HealthRepository(() async => throw Exception('offline'));
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();
    expect(find.text('API unreachable'), findsOneWidget);
    expect(find.textContaining('offline'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
