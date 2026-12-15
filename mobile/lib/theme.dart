import 'package:material_ui/material_ui.dart';

/// Tema Aplikasi ME — Terinspirasi dari editorial minimalis fashion ZARA & cek-beranda.html
class TemaAplikasi {
  /// Satu-satunya font aplikasi (Inter), dibundel di assets/fonts.
  static const String fontTeks = 'Inter';

  // Palet Warna dari cek-beranda.html & DESIGN.md
  static const Color primary = Color(0xFF000000);
  static const Color surfaceBright = Color(0xFFF9F9F9);
  static const Color surfaceLight = Color(0xFFF7F7F7);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color surfaceContainer = Color(0xFFEEEEEE);
  static const Color surfaceContainerLow = Color(0xFFF3F3F4);
  static const Color surfaceContainerHigh = Color(0xFFE8E8E8);
  static const Color borderGray = Color(0xFFE5E5E5);
  static const Color secondary = Color(0xFF5E5E5E);
  static const Color mutedGray = Color(0xFF767676);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color errorColor = Color(0xFFBA1A1A);
  static const Color successColor = Color(0xFF4CAF50);
  static const Color warningColor = Color(0xFFFFA726);

  // Skala tipografi: tidak ada teks di bawah 12 sp; satu keluarga font (Inter) di semua teks.
  static const TextTheme _teksTema = TextTheme(
    displayLarge: TextStyle(fontSize: 40, fontWeight: FontWeight.w600, height: 1.15),
    displayMedium: TextStyle(fontSize: 34, fontWeight: FontWeight.w600, height: 1.15),
    displaySmall: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, height: 1.2),
    headlineLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, height: 1.2),
    headlineMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, height: 1.25),
    headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, height: 1.25),
    titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.3),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.35),
    titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.35),
    bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.45),
    bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.45),
    bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.4),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.4),
    labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.4),
    labelSmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.4),
  );

  static ThemeData get tema {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: surfaceBright,
      primaryColor: primary,
      fontFamily: fontTeks,
      textTheme: _teksTema,
      colorScheme: const ColorScheme.light(
        primary: primary,
        onPrimary: onPrimary,
        surface: surfaceBright,
        onSurface: primary,
        error: errorColor,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceWhite,
        foregroundColor: primary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          color: primary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(2)),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary, width: 1),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(2)),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceWhite,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: borderGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: borderGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: errorColor),
        ),
        labelStyle: const TextStyle(color: secondary, fontSize: 14),
        hintStyle: const TextStyle(color: mutedGray, fontSize: 14),
      ),
      dividerTheme: const DividerThemeData(
        color: borderGray,
        thickness: 0.8,
        space: 1,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: primary,
      ),
    );
  }
}
