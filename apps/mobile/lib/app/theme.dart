import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ---------------------------------------------------------------------------------------------------
// DutyLink UI: the design tokens and the theme every screen draws with.
//
// Brand: a deep institutional navy (#1B3168) for primary actions and accents, #333333 text, light only.
// Layout v2 (owner, 6 Dec 2026, "it is not must to keep it as it is now"): pages sit on a soft cool
// grey canvas and everything on them is a white layer (cards, rows, fields) with a soft navy shadow;
// top bars are white with a navy title; the chosen place of the navigation is a solid navy pill; Home
// opens on a navy gradient greeting. One font (Inter, bundled), a spacing scale, rounded shapes.
// ---------------------------------------------------------------------------------------------------

/// The colours of one look (light or dark). Every screen draws with the names below, which follow the
/// look in use; the app redraws everything when the look changes (Settings → Appearance).
class Palette {
  const Palette({
    required this.brightness,
    required this.navy,
    required this.navyHover,
    required this.navySoft,
    required this.surface,
    required this.textDark,
    required this.textMuted,
    required this.surfaceSoft,
    required this.canvas,
    required this.cardBorder,
    required this.layerShadow,
    required this.sky,
    required this.skySoft,
    required this.sun,
    required this.sunSoft,
    required this.leaf,
    required this.leafSoft,
    required this.violet,
    required this.violetSoft,
    required this.rose,
    required this.roseSoft,
    required this.borderSoft,
    required this.navBorder,
    required this.inputBorder,
    required this.statusOk,
    required this.statusWarn,
    required this.statusBad,
    required this.okSoft,
    required this.warnSoft,
    required this.badSoft,
    required this.gradient,
  });

  final Brightness brightness;
  final Color navy,
      navyHover,
      navySoft,
      surface,
      textDark,
      textMuted,
      surfaceSoft,
      canvas;
  final Color cardBorder, layerShadow;
  final Color sky,
      skySoft,
      sun,
      sunSoft,
      leaf,
      leafSoft,
      violet,
      violetSoft,
      rose,
      roseSoft;
  final Color borderSoft, navBorder, inputBorder;
  final Color statusOk, statusWarn, statusBad, okSoft, warnSoft, badSoft;
  final List<Color> gradient;

  /// The light look: white layers on a soft grey canvas, navy for actions and titles.
  static const light = Palette(
    brightness: Brightness.light,
    navy: Color(0xFF1B3168),
    navyHover: Color(0xFF13234D),
    navySoft: Color(0xFFE8ECF5),
    surface: Color(0xFFFFFFFF),
    textDark: Color(0xFF333333),
    textMuted: Color(0xFF6B7280),
    surfaceSoft: Color(0xFFF4F6F9),
    canvas: Color(0xFFF1F3F8),
    cardBorder: Color(0xFFE6E9F0),
    layerShadow: Color(0x291B3168),
    sky: Color(0xFF0088CC),
    skySoft: Color(0xFFE1F3FC),
    sun: Color(0xFFD98E00),
    sunSoft: Color(0xFFFFF3D6),
    leaf: Color(0xFF14915A),
    leafSoft: Color(0xFFE2F5EB),
    violet: Color(0xFF6A4BD6),
    violetSoft: Color(0xFFEEE9FC),
    rose: Color(0xFFD23F66),
    roseSoft: Color(0xFFFCE8EE),
    borderSoft: Color(0xFFDEE2E6),
    navBorder: Color(0xFFE5E7EB),
    inputBorder: Color(0xFFCED4DA),
    statusOk: Color(0xFF0B7A64),
    statusWarn: Color(0xFFB45309),
    statusBad: Color(0xFFB42318),
    okSoft: Color(0xFFE6F4F0),
    warnSoft: Color(0xFFFDF2E3),
    badSoft: Color(0xFFFDECEA),
    gradient: [Color(0xFF1B3168), Color(0xFF1D4E9A), Color(0xFF0088CC)],
  );

  /// The dark look: deep blue-grey layers, light text, and a brighter blue for actions so it reads on
  /// the dark (and white on it still reads).
  static const dark = Palette(
    brightness: Brightness.dark,
    navy: Color(0xFF3D6AD6),
    navyHover: Color(0xFF2F57B8),
    navySoft: Color(0xFF22314F),
    surface: Color(0xFF18202B),
    textDark: Color(0xFFE7EAF0),
    textMuted: Color(0xFF9AA4B5),
    surfaceSoft: Color(0xFF1F2835),
    canvas: Color(0xFF0E131B),
    cardBorder: Color(0xFF263040),
    layerShadow: Color(0x66000000),
    sky: Color(0xFF34AEE8),
    skySoft: Color(0xFF12303F),
    sun: Color(0xFFF2B33D),
    sunSoft: Color(0xFF3A2E12),
    leaf: Color(0xFF3CC383),
    leafSoft: Color(0xFF123526),
    violet: Color(0xFF9C86F5),
    violetSoft: Color(0xFF2A2348),
    rose: Color(0xFFF2668B),
    roseSoft: Color(0xFF3D1A25),
    borderSoft: Color(0xFF2D3746),
    navBorder: Color(0xFF263040),
    inputBorder: Color(0xFF3A4556),
    statusOk: Color(0xFF2BB592),
    statusWarn: Color(0xFFF0A33A),
    statusBad: Color(0xFFF2665B),
    okSoft: Color(0xFF12352C),
    warnSoft: Color(0xFF3A2A12),
    badSoft: Color(0xFF3D1C1A),
    gradient: [Color(0xFF16264D), Color(0xFF17305E), Color(0xFF0E4F73)],
  );
}

Palette _palette = Palette.light;

/// The look in use; set by the app before it draws (light unless the person chose dark).
Palette get palette => _palette;
void usePalette(Palette p) => _palette = p;

/// White on the brand colours, gradients and photographs: stays white in both looks.
const onBrand = Color(0xFFFFFFFF);

Color get navy => _palette.navy;
Color get navyHover => _palette.navyHover;

/// A navy tint for selected states, icon tiles and highlights.
Color get navySoft => _palette.navySoft;

/// The colour of layers: cards, rows, fields, sheets (white in the light look).
Color get white => _palette.surface;
Color get textDark => _palette.textDark;

/// Secondary text: dates, hints, captions.
Color get textMuted => _palette.textMuted;
Color get surfaceSoft => _palette.surfaceSoft;

/// The page background: white cards and rows stand out on it in layers.
Color get canvas => _palette.canvas;

/// The thin edge of a card on the canvas.
Color get cardBorder => _palette.cardBorder;

/// The soft shadow under layers.
Color get layerShadow => _palette.layerShadow;

/// Bright accents (v3, owner 8 Dec 2026: "more attention"): Rwanda's sky blue and sun, a fresh
/// green, violet and rose, each with a soft tint. They colour icons, pictures, badges and highlights so
/// a screen reads at a glance; navy stays the colour of actions and titles.
Color get sky => _palette.sky;
Color get skySoft => _palette.skySoft;
Color get sun => _palette.sun;
Color get sunSoft => _palette.sunSoft;
Color get leaf => _palette.leaf;
Color get leafSoft => _palette.leafSoft;
Color get violet => _palette.violet;
Color get violetSoft => _palette.violetSoft;
Color get rose => _palette.rose;
Color get roseSoft => _palette.roseSoft;

/// The colour of a picture without a photo (a person, a group), always the same for one name; the
/// same in both looks so a person keeps their colour.
const pictureColors = [
  Color(0xFF1B3168),
  Color(0xFF0088CC),
  Color(0xFF14915A),
  Color(0xFFD97706),
  Color(0xFF6A4BD6),
  Color(0xFFD23F66),
  Color(0xFF00897B),
  Color(0xFF3949AB),
];
Color pictureColorFor(String name) {
  var h = 0;
  for (final c in name.trim().toLowerCase().codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return pictureColors[h % pictureColors.length];
}

/// The greeting at the top of Home (and other brand headers): navy into Rwanda's sky blue.
LinearGradient get brandGradient => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: _palette.gradient,
  stops: const [0, 0.55, 1],
);
Color get borderSoft => _palette.borderSoft;
Color get navBorder => _palette.navBorder;
Color get inputBorder => _palette.inputBorder;

/// Navy tint laid over hero photographs: rgba(27, 49, 104, 0.85).
const heroOverlay = Color.fromRGBO(27, 49, 104, 0.85);

/// Status colours (done / needs care / problem) and their soft backgrounds; not branding.
Color get teal => _palette.statusOk;
Color get statusOk => _palette.statusOk;
Color get statusWarn => _palette.statusWarn;
Color get statusBad => _palette.statusBad;
Color get okSoft => _palette.okSoft;
Color get warnSoft => _palette.warnSoft;
Color get badSoft => _palette.badSoft;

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
        brightness: _palette.brightness,
      ).copyWith(
        primary: navy,
        onPrimary: onBrand,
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
    scaffoldBackgroundColor: canvas,
    canvasColor: white,
    textTheme: text,
    dividerTheme: DividerThemeData(color: navBorder, space: 1),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),

    // Top bars: white with a navy title and a thin line under them; a soft shadow once the page
    // scrolls under them.
    appBarTheme: AppBarTheme(
      backgroundColor: white,
      foregroundColor: navy,
      surfaceTintColor: Colors.transparent,
      shadowColor: layerShadow,
      elevation: 0,
      scrolledUnderElevation: 3,
      centerTitle: false,
      shape: Border(bottom: BorderSide(color: navBorder)),
      titleTextStyle: text.titleLarge?.copyWith(
        color: navy,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: _palette.brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
        statusBarBrightness: _palette.brightness,
        systemNavigationBarColor: white,
        systemNavigationBarIconBrightness:
            _palette.brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
      ),
    ),

    // Primary navigation: white with a soft shadow; the chosen place is a solid navy pill.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: white,
      surfaceTintColor: Colors.transparent,
      shadowColor: layerShadow,
      elevation: 8,
      height: 70,
      indicatorColor: navy,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? onBrand : textMuted,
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
      indicatorColor: navy,
      indicatorShape: const StadiumBorder(),
      selectedIconTheme: const IconThemeData(color: onBrand),
      unselectedIconTheme: IconThemeData(color: textMuted),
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
        foregroundColor: onBrand,
        shape: roundM,
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
      ).copyWith(backgroundColor: _navyButton()),
    ),
    // The one button that floats is bright, so it is found at once.
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: sky,
      foregroundColor: onBrand,
      hoverColor: navy,
      focusColor: navy,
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
        side: BorderSide(color: navy, width: 1.2),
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
        foregroundColor: WidgetStatePropertyAll(navy),
        side: WidgetStatePropertyAll(BorderSide(color: borderSoft)),
        textStyle: WidgetStatePropertyAll(text.labelLarge),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: navy,
      contentTextStyle: text.bodyMedium?.copyWith(color: onBrand),
      actionTextColor: onBrand,
      behavior: SnackBarBehavior.floating,
      shape: roundM,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: navy,
        borderRadius: BorderRadius.circular(Radii.s),
      ),
      textStyle: text.bodySmall?.copyWith(color: onBrand),
    ),
    badgeTheme: BadgeThemeData(backgroundColor: statusBad),

    // Expandable rows: white, the title turning navy when open.
    expansionTileTheme: ExpansionTileThemeData(
      backgroundColor: white,
      collapsedBackgroundColor: white,
      textColor: navy,
      collapsedTextColor: textDark,
      iconColor: navy,
      collapsedIconColor: textMuted,
      shape: Border(),
      collapsedShape: Border(),
    ),

    // Cards: white layers on the canvas, a thin edge, a soft navy shadow and rounded corners.
    cardTheme: CardThemeData(
      color: white,
      surfaceTintColor: Colors.transparent,
      shadowColor: layerShadow,
      elevation: 1.5,
      margin: EdgeInsets.zero,
      // Rows inside paint white; the rounded corners must cut them.
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.l)),
        side: BorderSide(color: cardBorder),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: white,
      selectedColor: navySoft,
      checkmarkColor: navy,
      side: BorderSide(color: borderSoft),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
      ),
      labelStyle: text.labelLarge?.copyWith(color: navy),
      secondaryLabelStyle: text.labelLarge?.copyWith(color: navy),
    ),
    // Rows are white on the canvas, so a plain list reads as one white block.
    listTileTheme: ListTileThemeData(
      tileColor: white,
      selectedTileColor: navySoft,
      selectedColor: navy,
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
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: borderSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: white,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
      ),
    ),
    // Fields: a white box with a light edge that turns navy when typing.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Space.l,
        vertical: 14,
      ),
      labelStyle: text.bodyMedium?.copyWith(color: textMuted),
      hintStyle: text.bodyMedium?.copyWith(color: textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
        borderSide: BorderSide(color: inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
        borderSide: BorderSide(color: inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.m)),
        borderSide: BorderSide(color: navy, width: 2),
      ),
      errorBorder: OutlineInputBorder(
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
        (s) => s.contains(WidgetState.selected) ? onBrand : null,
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
    progressIndicatorTheme: ProgressIndicatorThemeData(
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
