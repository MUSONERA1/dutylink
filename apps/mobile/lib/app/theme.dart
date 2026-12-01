import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ---------------------------------------------------------------------------------------------------
// DutyLink UI: the design tokens and the theme every screen draws with.
//
// Brand (owner brief, Nov 2026): a deep institutional navy for headers and primary actions, a pure
// white canvas with #333333 text, and a soft cool off-white only for secondary surfaces. Light only.
// On top of it: one font (Inter, bundled), a spacing scale, rounded shapes, thin borders instead of
// heavy shadows, and tinted "soft" colours for selected states, icon tiles and status pills.
// ---------------------------------------------------------------------------------------------------

const navy = Color(0xFF1B3168);
const navyHover = Color(0xFF13234D);

/// A navy tint for selected states, icon tiles and highlights.
const navySoft = Color(0xFFE8ECF5);
const white = Color(0xFFFFFFFF);
const textDark = Color(0xFF333333);

/// Secondary text: dates, hints, captions.
const textMuted = Color(0xFF6B7280);
const surfaceSoft = Color(0xFFF4F6F9);
const borderSoft = Color(0xFFDEE2E6);
const navBorder = Color(0xFFE5E7EB);
const inputBorder = Color(0xFFCED4DA);

/// Navy tint laid over hero photographs: rgba(27, 49, 104, 0.85).
const heroOverlay = Color.fromRGBO(27, 49, 104, 0.85);

/// Teal is kept only as a small accent (icons, success).
const teal = Color(0xFF0B7A64);

/// Status colours (done / needs care / problem) and their soft backgrounds; not branding.
const statusOk = teal;
const statusWarn = Color(0xFFB45309);
const statusBad = Color(0xFFB42318);
const okSoft = Color(0xFFE6F4F0);
const warnSoft = Color(0xFFFDF2E3);
const badSoft = Color(0xFFFDECEA);

/// The font of the whole app (bundled in assets/fonts, SIL Open Font License).
const appFont = 'Inter';

/// Spacing scale: every gap and padding is one of these.
abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

/// Corner radii.
abstract final class Radii {
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
}

/// Widths: below [compact] a phone (bottom bar); from [wide] a side rail; pages are kept to
/// [readable] so lines stay short on big screens.
abstract final class Breakpoints {
  static const compact = 600.0;
  static const wide = 840.0;
  static const extended = 1200.0;
  static const readable = 820.0;

  /// Sign-in and other short forms.
  static const form = 480.0;
}

WidgetStateProperty<Color?> _navyButton() => WidgetStateProperty.resolveWith(
  (states) => states.contains(WidgetState.disabled)
      ? navy.withValues(alpha: 0.35)
      : (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.focused))
      ? navyHover
      : navy,
);

TextTheme _text(TextTheme base) {
  TextStyle? s(TextStyle? t, double size, FontWeight w, {double? h}) =>
      t?.copyWith(fontSize: size, fontWeight: w, height: h, letterSpacing: 0);
  return base
      .copyWith(
        headlineSmall: s(base.headlineSmall, 24, FontWeight.w800, h: 1.2),
        titleLarge: s(base.titleLarge, 20, FontWeight.w700, h: 1.25),
        titleMedium: s(base.titleMedium, 16, FontWeight.w700, h: 1.3),
        titleSmall: s(base.titleSmall, 14, FontWeight.w700, h: 1.3),
        bodyLarge: s(base.bodyLarge, 16, FontWeight.w400, h: 1.45),
        bodyMedium: s(base.bodyMedium, 14, FontWeight.w400, h: 1.45),
        bodySmall: s(base.bodySmall, 12.5, FontWeight.w400, h: 1.4),
        labelLarge: s(base.labelLarge, 14, FontWeight.w600),
        labelMedium: s(base.labelMedium, 12.5, FontWeight.w600),
        labelSmall: s(base.labelSmall, 11.5, FontWeight.w600),
      )
      .apply(fontFamily: appFont, bodyColor: textDark, displayColor: textDark)
      .copyWith(
        bodySmall: s(
          base.bodySmall,
          12.5,
          FontWeight.w400,
          h: 1.4,
        )?.copyWith(fontFamily: appFont, color: textMuted),
      );
}

ThemeData buildTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: navy,
        brightness: Brightness.light,
      ).copyWith(
        primary: navy,
        onPrimary: white,
        primaryContainer: navySoft,
        onPrimaryContainer: navy,
        secondary: teal,
        secondaryContainer: navySoft,
        onSecondaryContainer: navy,
        error: statusBad,
        errorContainer: badSoft,
        surface: white,
        onSurface: textDark,
        onSurfaceVariant: textMuted,
        surfaceContainerLowest: white,
        surfaceContainerLow: white,
        surfaceContainer: surfaceSoft,
        surfaceContainerHigh: surfaceSoft,
        surfaceContainerHighest: surfaceSoft,
        outline: inputBorder,
        outlineVariant: borderSoft,
      );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: appFont,
    visualDensity: VisualDensity.standard,
  );
  final text = _text(base.textTheme);
  const roundM = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
  );

  return base.copyWith(
    scaffoldBackgroundColor: white,
    canvasColor: white,
    textTheme: text,
    dividerTheme: const DividerThemeData(color: navBorder, space: 1),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),

    // Main header: solid navy, white text.
    appBarTheme: AppBarTheme(
      backgroundColor: navy,
      foregroundColor: white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(color: white, fontSize: 19),
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),

    // Primary navigation: white, navy items with a soft pill behind the chosen one.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 66,
      indicatorColor: navySoft,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? navy : textMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: appFont,
          fontSize: 11.5,
          color: states.contains(WidgetState.selected) ? navy : textMuted,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: white,
      indicatorColor: navySoft,
      indicatorShape: const StadiumBorder(),
      selectedIconTheme: const IconThemeData(color: navy),
      unselectedIconTheme: const IconThemeData(color: textMuted),
      selectedLabelTextStyle: text.labelLarge?.copyWith(color: navy),
      unselectedLabelTextStyle: text.labelLarge?.copyWith(
        color: textMuted,
        fontWeight: FontWeight.w500,
      ),
    ),

    // Primary action blocks: solid navy, white text, darker on hover/press.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: white,
        shape: roundM,
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
      ).copyWith(backgroundColor: _navyButton()),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: navy,
      foregroundColor: white,
      hoverColor: navyHover,
      focusColor: navyHover,
      elevation: 3,
      highlightElevation: 4,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.l)),
      ),
      extendedTextStyle: text.labelLarge?.copyWith(fontSize: 15),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: navy,
        side: const BorderSide(color: navy, width: 1.2),
        shape: roundM,
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: navy,
        shape: roundM,
        textStyle: text.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: navy),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? navySoft : white,
        ),
        foregroundColor: const WidgetStatePropertyAll(navy),
        side: const WidgetStatePropertyAll(BorderSide(color: borderSoft)),
        textStyle: WidgetStatePropertyAll(text.labelLarge),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: navy,
      contentTextStyle: text.bodyMedium?.copyWith(color: white),
      actionTextColor: white,
      behavior: SnackBarBehavior.floating,
      shape: roundM,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: navy,
        borderRadius: BorderRadius.circular(Radii.s),
      ),
      textStyle: text.bodySmall?.copyWith(color: white),
    ),
    badgeTheme: const BadgeThemeData(backgroundColor: statusBad),

    // Expandable rows / category banners: solid navy with white text.
    expansionTileTheme: const ExpansionTileThemeData(
      backgroundColor: navy,
      collapsedBackgroundColor: navy,
      textColor: white,
      collapsedTextColor: white,
      iconColor: white,
      collapsedIconColor: white,
      shape: Border(),
      collapsedShape: Border(),
    ),

    // Cards: white with a thin border and rounded corners, no heavy shadow.
    cardTheme: const CardThemeData(
      color: white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.l)),
        side: BorderSide(color: navBorder),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: white,
      selectedColor: navySoft,
      checkmarkColor: navy,
      side: const BorderSide(color: borderSoft),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
      ),
      labelStyle: text.labelLarge?.copyWith(color: navy),
      secondaryLabelStyle: text.labelLarge?.copyWith(color: navy),
    ),
    listTileTheme: ListTileThemeData(
      tileColor: Colors.transparent,
      iconColor: navy,
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.l),
      minVerticalPadding: 10,
      titleTextStyle: text.bodyLarge?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
      subtitleTextStyle: text.bodySmall?.copyWith(fontSize: 13),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.xl)),
      ),
      titleTextStyle: text.titleLarge,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: borderSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
      ),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: white,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
      ),
    ),
    // Fields: a soft filled box that turns navy-edged when typing.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceSoft,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Space.l,
        vertical: 14,
      ),
      labelStyle: text.bodyMedium?.copyWith(color: textMuted),
      hintStyle: text.bodyMedium?.copyWith(color: textMuted),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
        borderSide: BorderSide(color: borderSoft),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
        borderSide: BorderSide(color: borderSoft),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
        borderSide: BorderSide(color: navy, width: 2),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
        borderSide: BorderSide(color: statusBad),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? navy : null,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? white : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? navy : null,
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? navy : null,
      ),
    ),
    scrollbarTheme: ScrollbarThemeData(
      radius: const Radius.circular(Radii.s),
      thickness: const WidgetStatePropertyAll(6),
      thumbColor: WidgetStatePropertyAll(navy.withValues(alpha: 0.25)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: navy,
      linearTrackColor: navySoft,
    ),
  );
}

/// A button that is only as wide as it needs to be. The theme makes every filled and outlined button
/// as wide as its parent; beside other widgets (a list tile, a row, a wrap) use this one instead.
final ButtonStyle compactButton = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(const Size(0, 44)),
);
