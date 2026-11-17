import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class AccessibleTheme {
  static ThemeData lightTheme({bool isHighContrast = false}) {
    if (isHighContrast) {
      return ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.highContrastBackground,
        primaryColor: AppColors.highContrastAccent,
        cardColor: AppColors.highContrastSurface,
        textTheme: const TextTheme(
          displayLarge: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.highContrastText,
            letterSpacing: 1.2,
            height: 1.6,
          ),
          bodyLarge: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.highContrastText,
            letterSpacing: 1.1,
            height: 1.7,
          ),
          bodyMedium: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.white,
            letterSpacing: 1.0,
            height: 1.6,
          ),
        ),
      );
    }

    return ThemeData(
      brightness: Brightness.light,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.backgroundLight,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.surfaceLight,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1A237E),
          letterSpacing: 0.5,
          height: 1.5,
        ),
        bodyLarge: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: Color(0xFF263238),
          height: 1.6,
        ),
        bodyMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.normal,
          color: Color(0xFF37474F),
          height: 1.5,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(120, 52), // Accessible touch target >= 48dp
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
