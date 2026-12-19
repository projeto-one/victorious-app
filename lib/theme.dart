import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cores do app. As cores da marca são fixas; fundo, cartões, bordas e textos
/// mudam conforme o tema (claro ou escuro).
/// Informações para diagnóstico, mostradas em Perfil > Sobre o app.
class AppDiag {
  static String bgAudio = 'não iniciado';
}

class AppColors {
  /// Definido pelo app conforme o tema em uso (ver [ThemeController]).
  static bool isDark = true;

  // Marca (iguais nos dois temas)
  static const primary = Color(0xFF5B6CFF);
  static const purple = Color(0xFF9B5CF6);
  static const accent = Color(0xFF4F7DFF);
  static const violet = Color(0xFF7C5CFF);
  static const success = Color(0xFF34D399);
  static const danger = Color(0xFFF87171);

  // Variam com o tema
  static Color get background => isDark ? const Color(0xFF0A0A1A) : const Color(0xFFF4F5FB);
  static Color get surface => isDark ? const Color(0xFF12122B) : Colors.white;
  static Color get surfaceAlt => isDark ? const Color(0xFF1A1A38) : const Color(0xFFECEEF9);
  static Color get border => isDark ? const Color(0xFF2A2A4D) : const Color(0xFFDCDFF0);
  static Color get textPrimary => isDark ? Colors.white : const Color(0xFF14142B);
  static Color get textSecondary => isDark ? const Color(0xFF9A9AB5) : const Color(0xFF5E607A);

  static const gradient = LinearGradient(
    colors: [primary, purple],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

/// Guarda a escolha da pessoa: automático (segue o celular), claro ou escuro.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController._() : super(ThemeMode.system);
  static final I = ThemeController._();
  static const _key = 'theme_mode';

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      value = switch (p.getString(_key)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    } catch (_) {}
  }

  Future<void> set(ThemeMode mode) async {
    value = mode;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, mode.name);
    } catch (_) {}
  }

  static String label(ThemeMode m) => switch (m) {
        ThemeMode.light => 'Claro',
        ThemeMode.dark => 'Escuro',
        ThemeMode.system => 'Automático',
      };
}

class AppTheme {
  static TextStyle heading(double size, {Color? color, FontWeight weight = FontWeight.w700}) =>
      GoogleFonts.outfit(fontSize: size, fontWeight: weight, color: color ?? AppColors.textPrimary, height: 1.2);

  static TextStyle body(double size, {Color? color, FontWeight weight = FontWeight.w400}) =>
      GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color ?? AppColors.textSecondary, height: 1.5);

  static ThemeData get dark => _build(Brightness.dark);
  static ThemeData get light => _build(Brightness.light);

  static ThemeData _build(Brightness b) {
    final isDark = b == Brightness.dark;
    final bg = isDark ? const Color(0xFF0A0A1A) : const Color(0xFFF4F5FB);
    final surface = isDark ? const Color(0xFF12122B) : Colors.white;
    final surfaceAlt = isDark ? const Color(0xFF1A1A38) : const Color(0xFFECEEF9);
    final border = isDark ? const Color(0xFF2A2A4D) : const Color(0xFFDCDFF0);
    final text = isDark ? Colors.white : const Color(0xFF14142B);
    final base = isDark ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: (isDark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
        primary: AppColors.primary,
        secondary: AppColors.purple,
        surface: surface,
        error: AppColors.danger,
        onSurface: text,
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: text, displayColor: text),
      appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, foregroundColor: text, elevation: 0),
      dialogTheme: DialogThemeData(backgroundColor: surface),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: surface),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceAlt,
        contentTextStyle: TextStyle(color: text),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.primary),
      dividerColor: border,
    );
  }
}
