import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Surface and background colours (owner brief, Nov 2026): a deep institutional navy
/// for headers and action blocks, a pure white canvas, and a soft cool off-white only for
/// secondary surfaces.
const navy = Color(0xFF1B3168);
const navyHover = Color(0xFF13234D);
const white = Color(0xFFFFFFFF);
const textDark = Color(0xFF333333);
const surfaceSoft = Color(0xFFF4F6F9);
const borderSoft = Color(0xFFDEE2E6);
const navBorder = Color(0xFFE5E7EB);
const inputBorder = Color(0xFFCED4DA);

/// Navy tint laid over hero photographs: rgba(27, 49, 104, 0.85).
const heroOverlay = Color.fromRGBO(27, 49, 104, 0.85);

/// Teal is kept only as a small accent (icons, success).
const teal = Color(0xFF0B7A64);

/// Status colours for schedule slots (filled / warning / needs replacement); not branding.
const statusOk = teal;
const statusWarn = Color(0xFFB45309);
const statusBad = Color(0xFFB42318);

WidgetStateProperty<Color?> _navyButton() => WidgetStateProperty.resolveWith(
  (states) => states.contains(WidgetState.disabled)
      ? navy.withValues(alpha: 0.35)
      : (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.focused))
      ? navyHover
      : navy,
);

ThemeData buildTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: navy,
        brightness: Brightness.light,
      ).copyWith(
        primary: navy,
        onPrimary: white,
        secondary: teal,
        surface: white,
        onSurface: textDark,
        surfaceContainerLowest: white,
        surfaceContainerLow: white,
        surfaceContainer: surfaceSoft,
        surfaceContainerHigh: surfaceSoft,
        surfaceContainerHighest: surfaceSoft,
        outline: inputBorder,
        outlineVariant: borderSoft,
      );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme);

  return base.copyWith(
    scaffoldBackgroundColor: white,
    canvasColor: white,
    textTheme: base.textTheme.apply(
      bodyColor: textDark,
      displayColor: textDark,
    ),
    dividerTheme: const DividerThemeData(color: navBorder, space: 1),

    // Main header: solid navy, white text.
    appBarTheme: const AppBarTheme(
      backgroundColor: navy,
      foregroundColor: white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),

    // Primary navigation: white, navy items (the 1 px top border is drawn in HomeShell).
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: surfaceSoft,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? navy : textDark,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          color: navy,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
    ),

    // Primary action blocks: solid navy, white text, darker on hover/press.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: white,
      ).copyWith(backgroundColor: _navyButton()),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: navy,
      foregroundColor: white,
      hoverColor: navyHover,
      focusColor: navyHover,
      elevation: 2,
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: navy,
        side: const BorderSide(color: navy),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: navy),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: navy),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: navy,
      contentTextStyle: TextStyle(color: white),
      actionTextColor: white,
    ),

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

    // Secondary surfaces: soft off-white with a thin light-grey border.
    cardTheme: const CardThemeData(
      color: surfaceSoft,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        side: BorderSide(color: borderSoft),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: surfaceSoft,
      side: BorderSide(color: borderSoft),
      labelStyle: TextStyle(color: navy, fontWeight: FontWeight.w600),
    ),
    listTileTheme: const ListTileThemeData(tileColor: white, iconColor: navy),
    dialogTheme: const DialogThemeData(
      backgroundColor: white,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: white,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: white,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderSide: BorderSide(color: inputBorder)),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: navy, width: 2),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: navy),
  );
}

/// A button that is only as wide as it needs to be. The theme makes every filled and outlined button
/// as wide as its parent; beside other widgets (a list tile, a row, a wrap) use this one instead.
final ButtonStyle compactButton = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(const Size(0, 44)),
);
