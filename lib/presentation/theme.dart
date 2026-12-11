import 'package:flutter/material.dart';

/// Paleta própria (nada de cores de marca real). Azul-noite de NOC com
/// destaque laranja de cabo drop.
abstract final class AppColors {
  static const Color background = Color(0xFF0E1A2B);
  static const Color surface = Color(0xFF16263D);
  static const Color accent = Color(0xFFFF8A3D);
  static const Color fiber = Color(0xFF4FD1C5);
  static const Color alert = Color(0xFFE5484D);
  static const Color pole = Color(0xFF8B6B4A);
  static const Color ladder = Color(0xFFC9CED6);
  static const Color sky = Color(0xFF1B3354);
  static const Color ground = Color(0xFF223B2E);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.dark,
    surface: AppColors.surface,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    cardTheme: const CardThemeData(color: AppColors.surface, margin: EdgeInsets.zero),
  );
}
