import 'package:dutylink/app/theme.dart';
import 'package:dutylink/app/ui.dart';
import 'package:dutylink/features/settings/push_providers.dart';
import 'package:dutylink/features/shell/home_shell.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(400, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
  await tester.pump();
}

void main() {
  group('the building blocks', () {
    testWidgets('a section: its title, how many wait, its content', (
      tester,
    ) async {
      await _pump(
        tester,
        const Section(
          title: 'Needs your attention',
          count: 3,
          child: Text('rows'),
        ),
      );
      expect(find.text('Needs your attention'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('rows'), findsOneWidget);
    });

    testWidgets('rows in a card are tappable and lined up', (tester) async {
      var tapped = 0;
      await _pump(
        tester,
        RowsCard(
          children: [
            ListRow(
              title: 'First',
              subtitle: 'one',
              icon: Icons.flag,
              onTap: () => tapped++,
            ),
            const ListRow(title: 'Second', icon: Icons.flag, tone: Tone.warn),
          ],
        ),
      );
      expect(find.byType(Divider), findsOneWidget);
      expect(
        find.byIcon(Icons.chevron_right_rounded),
        findsOneWidget,
      ); // only the tappable one
      await tester.tap(find.text('First'));
      expect(tapped, 1);
    });

    testWidgets('an empty page says what to do', (tester) async {
      await _pump(
        tester,
        EmptyState(
          icon: Icons.table_chart_outlined,
          title: 'No table yet.',
          body: 'Make one.',
          action: FilledButton(
            onPressed: () {},
            style: compactButton,
            child: const Text('New'),
          ),
        ),
      );
      expect(find.text('No table yet.'), findsOneWidget);
      expect(find.text('Make one.'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
    });

    testWidgets('pills and tiles take the colours of their tone', (
      tester,
    ) async {
      await _pump(
        tester,
        const Column(
          children: [
            Pill(label: 'Late', tone: Tone.bad),
            IconTile(Icons.check, tone: Tone.ok),
          ],
        ),
      );
      final text = tester.widget<Text>(find.text('Late'));
      expect(text.style?.color, statusBad);
      expect(toneColors(Tone.ok), (statusOk, okSoft));
    });

    testWidgets('on a wide screen a page keeps a readable width', (
      tester,
    ) async {
      await _pump(
        tester,
        const Readable(child: SizedBox.expand(key: Key('page'))),
        size: const Size(1400, 900),
      );
      expect(
        tester.getSize(find.byKey(const Key('page'))).width,
        Breakpoints.readable,
      );
    });
  });

  group('the main places', () {
    Future<void> shell(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: '/a',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, nav) => HomeShell(navigationShell: nav),
            branches: [
              for (final p in ['a', 'b', 'c', 'd'])
                StatefulShellBranch(
                  routes: [
                    GoRoute(path: '/$p', builder: (_, _) => Text('page $p')),
                  ],
                ),
            ],
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [deviceRegistrationProvider.overrideWith((ref) async {})],
          child: MaterialApp.router(
            theme: buildTheme(),
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('on a phone they are in a bar at the bottom', (tester) async {
      await shell(tester, const Size(390, 800));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byKey(const Key('nav-rail')), findsNothing);
      // Chats is the first place, as in a messenger; Home is the second.
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('page b'), findsOneWidget);
    });

    testWidgets('on a wide screen they are in a rail on the left', (
      tester,
    ) async {
      await shell(tester, const Size(1300, 900));
      expect(find.byKey(const Key('nav-rail')), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(
        find.text('DutyLink'),
        findsOneWidget,
      ); // the extended rail shows the name
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('page d'), findsOneWidget);
    });
  });
}
