import 'package:flutter/material.dart';

/// تم مینیمال با فضای سفید زیاد و گوشه‌های نرم.
///
/// فونت پیش‌فرض سیستم استفاده می‌شود؛ برای ظاهر یکدست فارسی می‌توانید
/// فایل Vazirmatn را در assets اضافه و `fontFamily` را اینجا ست کنید.
class AppTheme {
  AppTheme._();

  static const Color seed = Color(0xFF4F63D2);
  static const Color surface = Color(0xFFFBFAF7);
  static const Color ink = Color(0xFF1B1D24);
  static const Color subtle = Color(0xFF8A8F9C);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: surface,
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
          fontWeight: FontWeight.w600,
          color: ink,
          height: 1.4,
        ),
        bodyMedium: TextStyle(fontSize: 14, color: ink, height: 1.7),
        bodySmall: TextStyle(fontSize: 12, color: subtle, height: 1.6),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
          borderSide: const BorderSide(color: seed, width: 1.2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: scheme.primaryContainer,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(fontSize: 12.5, color: ink),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFEDEBE5),
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamilyFallback: const ['Vazirmatn', 'Tahoma'],
    );
  }
}
