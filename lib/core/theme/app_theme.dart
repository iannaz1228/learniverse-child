import 'package:flutter/material.dart';

abstract final class AppTheme {
  // Brand palette — high-contrast, child-friendly
  static const Color purple = Color(0xFF7C3AED);
  static const Color purpleLight = Color(0xFFA855F7);
  static const Color purpleDark = Color(0xFF5B21B6);
  static const Color sky = Color(0xFF06B6D4);
  static const Color sun = Color(0xFFF59E0B);
  static const Color grass = Color(0xFF10B981);
  static const Color berry = Color(0xFFEC4899);
  static const Color carrot = Color(0xFFF97316);
  static const Color cream = Color(0xFFFFFBEB);
  static const Color ink = Color(0xFF1E1B4B);

  // Module card colors matching HOME-UI-sample
  static const List<Color> moduleColors = [
    Color(0xFF6366F1), // indigo  — ABC / Reading
    Color(0xFF8B5CF6), // violet  — Math Magic
    Color(0xFF06B6D4), // cyan    — Art Explorers
    Color(0xFF10B981), // emerald — Science Stars
    Color(0xFFF59E0B), // amber   — Numbers
    Color(0xFFEC4899), // pink    — Stories
  ];

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: purple,
        brightness: Brightness.light,
      ),
    );
    return base.copyWith(
      scaffoldBackgroundColor: cream,
      textTheme: base.textTheme.apply(
        bodyColor: ink,
        displayColor: ink,
        fontFamily: 'Nunito', // fallback to system if not bundled
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 60),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: purple, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
      ),
    );
  }
}
