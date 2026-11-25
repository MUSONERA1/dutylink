import 'package:dutylink/features/groups/group_images.dart';
import 'package:dutylink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host({required bool onGroupPage}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => showGroupImageActions(
            context,
            groupId: 'g1',
            groupName: 'Station A',
            imageUrl: 'https://example.invalid/banner.jpg',
            onGroupPage: onGroupPage,
          ),
          child: const Text('tap'),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('tapping a group picture offers View image and View group', (
    tester,
  ) async {
    await tester.pumpWidget(host(onGroupPage: false));
    await tester.tap(find.text('tap'));
    await tester.pumpAndSettle();
    expect(find.text('View image'), findsOneWidget);
    expect(find.text('View group'), findsOneWidget);
  });

  testWidgets('on the group page itself only View image is offered', (
    tester,
  ) async {
    await tester.pumpWidget(host(onGroupPage: true));
    await tester.tap(find.text('tap'));
    await tester.pumpAndSettle();
    expect(find.text('View image'), findsOneWidget);
    expect(find.text('View group'), findsNothing);
  });

  testWidgets('View image opens the picture full screen', (tester) async {
    await tester.pumpWidget(host(onGroupPage: false));
    await tester.tap(find.text('tap'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('view-image')));
    await tester.pumpAndSettle();
    expect(find.byType(ImageViewerScreen), findsOneWidget);
    expect(find.text('Station A'), findsOneWidget);
  });
}
