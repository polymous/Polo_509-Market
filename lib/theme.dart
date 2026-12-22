import 'package:flutter/material.dart';

abstract final class Brand {
  static const blue = Color(0xFF10298E);
  static const red = Color(0xFFD0163A);
  static const displayFont = 'ArchivoExpanded';
  static const radius = 10.0;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Brand.blue,
        brightness: brightness,
      ).copyWith(
        primary: dark ? const Color(0xFFAFBEFF) : Brand.blue,
        onPrimary: dark ? const Color(0xFF0A1C66) : Colors.white,
        secondary: dark ? const Color(0xFFFF8A9C) : Brand.red,
        onSecondary: dark ? const Color(0xFF4A0413) : Colors.white,
        surface: dark ? const Color(0xFF0F131F) : Colors.white,
        onSurface: dark ? const Color(0xFFE8EBF5) : const Color(0xFF131829),
        onSurfaceVariant: dark
            ? const Color(0xFFA9B0C6)
            : const Color(0xFF565E76),
        surfaceContainer: dark
            ? const Color(0xFF1A2031)
            : const Color(0xFFEEF0F6),
        outline: dark ? const Color(0xFF6A7390) : const Color(0xFF80889F),
        outlineVariant: dark
            ? const Color(0xFF2C344A)
            : const Color(0xFFD9DDE8),
      );

  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Brand.radius),
  );
  const buttonText = TextStyle(
    fontFamily: 'Archivo',
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: 'Archivo',
    scaffoldBackgroundColor: scheme.surface,
  );

  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Archivo',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: shape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: shape,
        textStyle: buttonText,
        side: BorderSide(color: scheme.outline),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Brand.radius),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Brand.radius),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Brand.radius),
        borderSide: BorderSide(color: scheme.error),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surface,
      selectedColor: scheme.primary,
      side: BorderSide(color: scheme.outlineVariant),
      shape: shape,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      labelStyle: TextStyle(
        fontFamily: 'Archivo',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      secondaryLabelStyle: TextStyle(
        fontFamily: 'Archivo',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: scheme.onPrimary,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primary.withValues(alpha: dark ? .22 : .12),
      height: 68,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primary.withValues(alpha: dark ? .22 : .12),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      width: 380,
      shape: shape,
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
  );
}

/// Wide, heavy type for screen titles and the brand name.
TextStyle displayStyle(BuildContext context, double size, {Color? color}) =>
    TextStyle(
      fontFamily: Brand.displayFont,
      fontWeight: FontWeight.w800,
      fontSize: size,
      height: 1.1,
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );
