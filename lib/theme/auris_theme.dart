import 'package:flutter/material.dart';

class AurisTheme {
  static const Color gold = Color(0xFFD4AF37);
  static const Color black = Color(0xFF0B0B0E);
  static const Color white = Color(0xFFF7F7FA);

  static ThemeData light() {
    final base = ThemeData.dark(useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: black,
      colorScheme: base.colorScheme.copyWith(
        primary: gold,
        secondary: gold,
        surface: const Color(0xFF121218),
      ),
      textTheme: base.textTheme.apply(bodyColor: white, displayColor: white),
      appBarTheme: const AppBarTheme(
        backgroundColor: black,
        foregroundColor: white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF121218),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
