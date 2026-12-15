import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Cores e estilos tirados do design (Figma / FlutterFlow).
class AppColors {
  static const background = Color(0xFF0A0A1A);
  static const surface = Color(0xFF12122B);
  static const surfaceAlt = Color(0xFF1A1A38);
  static const border = Color(0xFF2A2A4D);
  static const primary = Color(0xFF5B6CFF);
  static const purple = Color(0xFF9B5CF6);
  static const accent = Color(0xFF4F7DFF);
  static const violet = Color(0xFF7C5CFF);
  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFF9A9AB5);
  static const success = Color(0xFF34D399);
  static const danger = Color(0xFFF87171);

  static const gradient = LinearGradient(
    colors: [primary, purple],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

class AppTheme {
  static TextStyle heading(double size, {Color color = Colors.white, FontWeight weight = FontWeight.w700}) =>
      GoogleFonts.outfit(fontSize: size, fontWeight: weight, color: color, height: 1.2);

  static TextStyle body(double size, {Color color = AppColors.textSecondary, FontWeight weight = FontWeight.w400}) =>
      GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color, height: 1.5);

  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.purple,
        surface: AppColors.surface,
        error: AppColors.danger,
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surfaceAlt,
        contentTextStyle: TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.primary),
      dividerColor: AppColors.border,
    );
  }
}
