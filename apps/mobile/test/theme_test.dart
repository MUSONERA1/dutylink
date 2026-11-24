import 'package:dutylink/app/hero_banner.dart';
import 'package:dutylink/app/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final theme = buildTheme();

  group('colours from the style brief', () {
    test('uses the exact navy, white, slate, off-white and border values', () {
      expect(navy, const Color(0xFF1B3168));
      expect(navyHover, const Color(0xFF13234D));
      expect(white, const Color(0xFFFFFFFF));
      expect(textDark, const Color(0xFF333333));
      expect(surfaceSoft, const Color(0xFFF4F6F9));
      expect(borderSoft, const Color(0xFFDEE2E6));
      expect(navBorder, const Color(0xFFE5E7EB));
    });

    test('hero tint is navy at 85% opacity', () {
      expect(heroOverlay.toARGB32() & 0x00FFFFFF, 0x1B3168);
      expect(heroOverlay.a, closeTo(0.85, 0.005));
    });
  });

  group('surfaces', () {
    test('main canvas is pure white with dark slate text', () {
      expect(theme.scaffoldBackgroundColor, white);
      expect(theme.colorScheme.surface, white);
      expect(theme.colorScheme.onSurface, textDark);
    });

    test('header is solid navy with white text', () {
      expect(theme.appBarTheme.backgroundColor, navy);
      expect(theme.appBarTheme.foregroundColor, white);
    });

    test('navigation bar is white with navy labels', () {
      expect(theme.navigationBarTheme.backgroundColor, white);
      final label = theme.navigationBarTheme.labelTextStyle!.resolve({});
      expect(label?.color, navy);
    });

    test('secondary cards use the soft off-white with a thin light border', () {
      expect(theme.cardTheme.color, surfaceSoft);
      final shape = theme.cardTheme.shape! as RoundedRectangleBorder;
      expect(shape.side.color, borderSoft);
      expect(shape.side.width, 1);
    });

    test('expandable rows are solid navy with white text', () {
      final t = theme.expansionTileTheme;
      expect(t.backgroundColor, navy);
      expect(t.collapsedBackgroundColor, navy);
      expect(t.textColor, white);
      expect(t.collapsedTextColor, white);
    });
  });

  group('primary action blocks', () {
    test('are navy, and darker on hover and press', () {
      final bg = theme.filledButtonTheme.style!.backgroundColor!;
      expect(bg.resolve({}), navy);
      expect(bg.resolve({WidgetState.hovered}), navyHover);
      expect(bg.resolve({WidgetState.pressed}), navyHover);
      expect(
        theme.filledButtonTheme.style!.foregroundColor!.resolve({}),
        white,
      );
    });

    test('floating action button is navy with white icon', () {
      expect(theme.floatingActionButtonTheme.backgroundColor, navy);
      expect(theme.floatingActionButtonTheme.foregroundColor, white);
      expect(theme.floatingActionButtonTheme.hoverColor, navyHover);
    });
  });

  group('hero banner', () {
    testWidgets(
      'puts a bold white heading and a white accent bar on the navy tint',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(body: HeroBanner(title: 'My Duties')),
          ),
        );
        final heading = tester.widget<Text>(find.text('My Duties'));
        expect(heading.style?.color, white);
        expect(heading.style?.fontWeight, FontWeight.w800);

        final bar = tester.widget<Container>(
          find.descendant(
            of: find.byType(AccentBar),
            matching: find.byType(Container),
          ),
        );
        expect((bar.decoration as BoxDecoration).color, white);

        final banner = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(HeroBanner),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = banner.decoration as BoxDecoration;
        expect(decoration.color, navy);
        expect(decoration.image, isNotNull); // photograph underneath the tint
        expect(decoration.image!.colorFilter, isNotNull);
      },
    );

    test('the tint uses the brief overlay colour', () {
      const filter = ColorFilter.mode(heroOverlay, BlendMode.srcOver);
      expect(HeroBanner.decoration.image!.colorFilter, filter);
    });
  });
}
