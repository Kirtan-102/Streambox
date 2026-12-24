import 'package:flutter/material.dart';

/// Dark, cinema-style theme. Original colours, no copied branding.
class AppTheme {
  AppTheme._();

  static const Color accent = Color(0xFFFF3D5A);
  static const Color background = Color(0xFF0B0B10);
  static const Color surface = Color(0xFF16161E);
  static const Color vipGold = Color(0xFFFFC107);
  static const Color available = Color(0xFF2ECC71); // green light
  static const Color unavailable = Color(0xFFE74C3C); // red light

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        surface: surface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
