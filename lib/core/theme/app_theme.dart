import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF1D4ED8);
  static const Color primarySoft = Color(0xFFDBEAFE);
  static const Color sheetBackground = Color(0xFFEBF1FD);
  static const Color pageBackground = Color(0xFFF4F6FC);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE5EAF5);
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color switchInactive = Color(0xFFCBD5E1);

  static const List<Color> alarmAccents = [
    Color(0xFF1D4ED8), // Biru
    Color(0xFF8B5CF6), // Ungu
    Color(0xFF9F1239), // Merah Marun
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
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.all(Colors.white),
          trackColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.primary;
            }
            return AppColors.switchInactive;
          }),
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        ),
      );

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
        ),
      );
}
