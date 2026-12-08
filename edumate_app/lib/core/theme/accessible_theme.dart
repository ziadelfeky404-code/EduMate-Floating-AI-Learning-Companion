import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Theme tokens shared by every screen so accessibility settings (especially
/// high contrast) are applied consistently instead of relying on hard-coded
/// light backgrounds that hide white text.
class AccessibleTheme {
  static const ColorScheme _contrastColorScheme = ColorScheme.dark(
    primary: AppColors.highContrastAccent,
    onPrimary: Colors.black,
    primaryContainer: AppColors.highContrastSurface,
    onPrimaryContainer: AppColors.highContrastText,
    secondary: AppColors.highContrastAccent,
    onSecondary: Colors.black,
    secondaryContainer: AppColors.highContrastSurface,
    onSecondaryContainer: AppColors.highContrastText,
    error: Color(0xFFFF7A7A),
    onError: Colors.black,
    surface: AppColors.highContrastSurface,
    onSurface: AppColors.highContrastText,
    surfaceContainerHighest: AppColors.highContrastSurface,
    onSurfaceVariant: AppColors.highContrastText,
    outline: AppColors.highContrastAccent,
    outlineVariant: AppColors.highContrastAccent,
    inverseSurface: Colors.white,
    onInverseSurface: Colors.black,
    inversePrimary: AppColors.highContrastAccent,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  /// True when the dark/high-contrast palette is active.
  static bool isHighContrast(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// A soft panel background that always contrasts with themed text.
  static Color softSurface(BuildContext context) => isHighContrast(context)
      ? AppColors.highContrastSurface
      : AppColors.paleBlue;

  /// An icon colour that stays visible on [softSurface].
  static Color softSurfaceIcon(BuildContext context) => isHighContrast(context)
      ? AppColors.highContrastAccent
      : AppColors.primary;

  /// A calm success-tinted panel that stays visible in high contrast.
  static Color positiveSurface(BuildContext context) => isHighContrast(context)
      ? AppColors.highContrastSurface
      : const Color(0xFFEAF7F1);

  static ThemeData lightTheme({bool isHighContrast = false}) {
    if (isHighContrast) {
      return _highContrastTheme();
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
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: AppColors.primary.withOpacity(0.08)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surfaceLight,
        indicatorColor: AppColors.paleBlue,
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
          height: 1.4,
        ),
        bodyLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
          height: 1.6,
        ),
        bodyMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.normal,
          color: AppColors.textSecondary,
          height: 1.5,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(120, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: AppColors.primary.withOpacity(0.15)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: AppColors.primary.withOpacity(0.15)),
        ),
      ),
    );
  }

  static ThemeData _highContrastTheme() {
    final base = ThemeData(
      brightness: Brightness.dark,
      colorScheme: _contrastColorScheme,
    );
    // apply() recolours *every* text style (bodySmall, labelLarge, titleMedium,
    // headlineMedium, ...) instead of only the three styles declared before.
    // This is what prevents white text from landing on a white/light surface.
    final text = base.textTheme.apply(
      bodyColor: AppColors.highContrastText,
      displayColor: AppColors.highContrastText,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.highContrastBackground,
      canvasColor: AppColors.highContrastBackground,
      primaryColor: AppColors.highContrastAccent,
      cardColor: AppColors.highContrastSurface,
      colorScheme: _contrastColorScheme,
      iconTheme: const IconThemeData(color: AppColors.highContrastText),
      primaryIconTheme: const IconThemeData(color: AppColors.highContrastText),
      dividerColor: AppColors.highContrastAccent,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.highContrastSurface,
        foregroundColor: AppColors.highContrastText,
        iconTheme: IconThemeData(color: AppColors.highContrastText),
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.highContrastSurface,
        indicatorColor: AppColors.highContrastAccent.withOpacity(0.28),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(color: AppColors.highContrastText),
        ),
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(
            color: AppColors.highContrastText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textTheme: text.copyWith(
        displayLarge: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: AppColors.highContrastText,
          height: 1.45,
        ),
        bodyLarge: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.highContrastText,
          height: 1.7,
        ),
        bodyMedium: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: AppColors.highContrastText,
          height: 1.6,
        ),
      ),
      primaryTextTheme: text,
      cardTheme: CardThemeData(
        color: AppColors.highContrastSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.highContrastAccent, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(120, 52),
          backgroundColor: AppColors.highContrastAccent,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.highContrastText, width: 2),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.highContrastSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: AppColors.highContrastAccent,
            width: 2,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: AppColors.highContrastAccent,
            width: 2,
          ),
        ),
        hintStyle: const TextStyle(color: AppColors.highContrastText),
        labelStyle: const TextStyle(color: AppColors.highContrastText),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.highContrastSurface,
        contentTextStyle: TextStyle(color: AppColors.highContrastText),
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.highContrastSurface,
        modalBackgroundColor: AppColors.highContrastSurface,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.highContrastSurface,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.highContrastAccent,
        inactiveTrackColor: AppColors.highContrastSurface,
        thumbColor: AppColors.highContrastText,
        overlayColor: AppColors.highContrastAccent.withOpacity(0.3),
        valueIndicatorColor: AppColors.highContrastAccent,
        valueIndicatorTextStyle: const TextStyle(color: Colors.black),
      ),
    );
  }
}
