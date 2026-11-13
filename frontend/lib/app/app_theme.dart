import 'package:flutter/material.dart';

class MindFoodColors {
  static const blue = Color(0xFF0A4EB3);
  static const red = Color(0xFFDE0616);
  static const gold = Color(0xFFFDD502);
  static const ink = Color(0xFF1F2937);
  static const muted = Color(0xFF667085);
  static const canvas = Color(0xFFF8F9FC);
  static const border = Color(0xFFE3E8EF);
  static const caution = Color(0xFF8B3C00);
  static const cautionBackground = Color(0xFFFFF4E5);
  static const success = Color(0xFF176B45);
  static const successBackground = Color(0xFFEAF7F0);
}

class MindFoodTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: MindFoodColors.blue,
      primary: MindFoodColors.blue,
      secondary: MindFoodColors.red,
      surface: Colors.white,
      error: MindFoodColors.red,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: MindFoodColors.canvas,
      fontFamily: 'Roboto',
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 34,
          height: 1.15,
          fontWeight: FontWeight.w800,
          color: MindFoodColors.ink,
        ),
        headlineMedium: TextStyle(
          fontSize: 27,
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: MindFoodColors.ink,
        ),
        titleLarge: TextStyle(
          fontSize: 21,
          height: 1.25,
          fontWeight: FontWeight.w700,
          color: MindFoodColors.ink,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          height: 1.3,
          fontWeight: FontWeight.w700,
          color: MindFoodColors.ink,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.55,
          color: MindFoodColors.ink,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.5,
          color: MindFoodColors.ink,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          height: 1.45,
          color: MindFoodColors.muted,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: MindFoodColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 76,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: MindFoodColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: MindFoodColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: MindFoodColors.blue, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          side: const BorderSide(color: MindFoodColors.blue, width: 1.2),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
