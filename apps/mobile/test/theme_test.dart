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
    test(
      'pages sit on a soft grey canvas; white surfaces with dark slate text',
      () {
        expect(theme.scaffoldBackgroundColor, canvas);
        expect(theme.colorScheme.surface, white);
        expect(theme.colorScheme.onSurface, textDark);
        expect(theme.listTileTheme.tileColor, white);
        expect(theme.inputDecorationTheme.fillColor, white);
      },
    );

    test('top bars are white with a navy title and a thin line under them', () {
      expect(theme.appBarTheme.backgroundColor, white);
      expect(theme.appBarTheme.foregroundColor, navy);
      expect(theme.appBarTheme.titleTextStyle?.color, navy);
      expect((theme.appBarTheme.shape! as Border).bottom.color, navBorder);
    });

    test('navigation bar is white; the chosen place is a solid navy pill', () {
      final nav = theme.navigationBarTheme;
      expect(nav.backgroundColor, white);
      expect(nav.indicatorColor, navy);
      expect(nav.iconTheme!.resolve({WidgetState.selected})?.color, white);
      expect(nav.labelTextStyle!.resolve({WidgetState.selected})?.color, navy);
      expect(nav.labelTextStyle!.resolve({})?.color, textMuted);
    });

    test(
      'cards are white layers: a thin edge, a soft shadow, rounded corners',
      () {
        expect(theme.cardTheme.color, white);
        expect(theme.cardTheme.elevation, greaterThan(0));
        final shape = theme.cardTheme.shape! as RoundedRectangleBorder;
        expect(shape.side.color, cardBorder);
        expect(shape.side.width, 1);
        expect(shape.borderRadius, BorderRadius.circular(Radii.l));
      },
    );

    test('one font for the whole app, Inter', () {
      expect(theme.textTheme.bodyMedium?.fontFamily, appFont);
      expect(theme.textTheme.titleLarge?.fontFamily, appFont);
      expect(appFont, 'Inter');
    });

    test('expandable rows are white, their title navy when open', () {
      final t = theme.expansionTileTheme;
      expect(t.backgroundColor, white);
      expect(t.collapsedBackgroundColor, white);
      expect(t.textColor, navy);
      expect(t.collapsedTextColor, textDark);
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

    test('the floating button is bright sky blue with a white icon', () {
      expect(theme.floatingActionButtonTheme.backgroundColor, sky);
      expect(theme.floatingActionButtonTheme.foregroundColor, white);
      expect(theme.floatingActionButtonTheme.hoverColor, navy);
    });

    test('a picture without a photo keeps one bright colour per name', () {
      expect(pictureColorFor('Alice'), pictureColorFor(' alice '));
      expect(pictureColors, contains(pictureColorFor('Bob')));
      expect(
        {
          for (final n in ['Ann', 'Bob', 'Cy', 'Dan', 'Eve', 'Fay'])
            pictureColorFor(n),
        }.length,
        greaterThan(2),
      );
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

  group('dark look', () {
    tearDown(() => usePalette(Palette.light));

    test(
      'layers turn dark and text light; white stays white on brand colours',
      () {
        usePalette(Palette.dark);
        final dark = buildTheme();
        expect(dark.brightness, Brightness.dark);
        expect(dark.scaffoldBackgroundColor, Palette.dark.canvas);
        expect(dark.cardTheme.color, Palette.dark.surface);
        expect(dark.textTheme.bodyMedium?.color, Palette.dark.textDark);
        expect(
          dark.filledButtonTheme.style!.foregroundColor!.resolve({}),
          onBrand,
        );
        expect(white, Palette.dark.surface);
        expect(onBrand, const Color(0xFFFFFFFF));
      },
    );
  });
}
