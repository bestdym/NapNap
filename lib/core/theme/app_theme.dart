import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Modern Minimalist Palette (Porcelain + Ink + Electric Cobalt)
  static const Color primary = Color(0xFF2563EB);
  static const Color primarySoft = Color(0xFFEFF6FF);
  static const Color ink = Color(0xFF0F172A);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textTertiary = Color(0xFF94A3B8);

  static const Color pageBackground = Color(0xFFF7F8FA);
  static const Color sheetBackground = Color(0xFFFFFFFF);
  static const Color subtleFill = Color(0xFFF1F5F9);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFECEFF4);
  static const Color switchInactive = Color(0xFFE2E8F0);
  static const Color liveGreen = Color(0xFF10B981);

  static const List<Color> alarmAccents = [
    Color(0xFF2563EB), // Cobalt Blue
    Color(0xFF7C3AED), // Violet
    Color(0xFFE11D48), // Rose
    Color(0xFF0D9488), // Teal
    Color(0xFFD97706), // Amber
  ];
}

class AppTheme {
  AppTheme._();

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          surface: AppColors.cardSurface,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.pageBackground,
        splashFactory: InkSparkle.splashFactory,
        dividerColor: AppColors.border,
      );

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
        ),
      );
}
