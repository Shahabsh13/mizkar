import 'package:flutter/material.dart';

/// تم اپ: پالت سبز چرمی و طلایی، هماهنگ با آیکون.
class AppTheme {
  AppTheme._();

  static const Color primary = Color(0xFF1F4D3B);
  static const Color primarySoft = Color(0xFFDDEBE2);
  static const Color gold = Color(0xFFB8893B);
  static const Color goldSoft = Color(0xFFF6E8CB);
  static const Color cream = Color(0xFFF8F2E6);
  static const Color surface = Color(0xFFFFFCF5);
  static const Color border = Color(0xFFE9DCC4);
  static const Color ink = Color(0xFF1E2B24);
  static const Color subtle = Color(0xFF7B8A80);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: primarySoft,
      onPrimaryContainer: const Color(0xFF123023),
      secondary: gold,
      onSecondary: Colors.white,
      secondaryContainer: goldSoft,
      onSecondaryContainer: const Color(0xFF4A3714),
      surface: surface,
      onSurface: ink,
      surfaceContainerLowest: surface,
      surfaceContainerLow: cream,
      surfaceContainer: const Color(0xFFF1E8D7),
      outline: border,
      outlineVariant: border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: cream,
      fontFamilyFallback: const ['Vazirmatn', 'Tahoma'],
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: ink,
          height: 1.35,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: ink,
          height: 1.4,
        ),
        bodyMedium: TextStyle(fontSize: 14, color: ink, height: 1.7),
        bodySmall: TextStyle(fontSize: 12, color: subtle, height: 1.6),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: cream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      bottomAppBarTheme: const BottomAppBarThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        height: 68,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 3,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary
              : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: const BorderSide(color: subtle, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: primarySoft,
        side: const BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(fontSize: 12.5, color: ink),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
