import 'package:flutter/material.dart';

class AppColors {
  static const Color bgDeep = Color(0xFF030B12);
  static const Color bgSurface = Color(0xFF071622);
  static const Color bgPanel = Color(0x88062030);
  static const Color cyan = Color(0xFF00F0FF);
  static const Color cyanSoft = Color(0xFF66F7FF);
  static const Color tealGlow = Color(0xFF0D4D63);
  static const Color violet = Color(0xFF38BDF8);
  static const Color gold = Color(0xFFFFB300);
  static const Color emerald = Color(0xFF10E8A0);
  static const Color crimson = Color(0xFFFF2E54);
  static const Color textPrimary = Color(0xFFF1FAFF);
  static const Color textSecondary = Color(0xFF8ABED4);
  static const Color borderCyan = Color(0x7300F0FF);
  static const Color borderViolet = Color(0x5538BDF8);
}

class AppTheme {
  static ThemeData darkTheme() {
    const scheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: AppColors.cyan,
      secondary: AppColors.violet,
      tertiary: AppColors.gold,
      surface: AppColors.bgSurface,
      error: AppColors.crimson,
      onPrimary: AppColors.bgDeep,
      onSecondary: Colors.white,
      onSurface: AppColors.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bgDeep,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
        iconTheme: IconThemeData(color: AppColors.cyan),
      ),
      cardTheme: CardThemeData(
        color: AppColors.bgPanel,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderCyan, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x99061B29),
        hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: AppColors.borderCyan),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: AppColors.borderCyan),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: AppColors.cyan, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.cyan,
          foregroundColor: AppColors.bgDeep,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.bgSurface,
        contentTextStyle: const TextStyle(color: AppColors.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.borderCyan),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
