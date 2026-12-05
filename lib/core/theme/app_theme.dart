import 'package:flutter/material.dart';
import 'app_tokens.dart';

abstract final class AppTheme {
  static ThemeData light({required bool arabic}) =>
      _build(Brightness.light, arabic);
  static ThemeData dark({required bool arabic}) =>
      _build(Brightness.dark, arabic);

  static ThemeData _build(Brightness brightness, bool arabic) {
    final dark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: brightness,
        ).copyWith(
          primary: dark ? AppColors.darkPrimary : AppColors.primary,
          onPrimary: dark ? AppColors.darkBackground : Colors.white,
          secondary: dark ? AppColors.darkTeal : AppColors.teal,
          surface: dark ? AppColors.darkSurface : Colors.white,
          onSurface: dark ? AppColors.darkText : AppColors.ink,
          error: dark ? AppColors.darkError : AppColors.error,
        );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final textTheme = base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    final lineHeight = arabic
        ? AppDimensions.arabicLineHeight
        : AppDimensions.latinLineHeight;
    return base.copyWith(
      scaffoldBackgroundColor: dark
          ? AppColors.darkBackground
          : AppColors.paper,
      textTheme: textTheme.copyWith(
        bodyLarge: textTheme.bodyLarge?.copyWith(height: lineHeight),
        bodyMedium: textTheme.bodyMedium?.copyWith(height: lineHeight),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? AppColors.darkBackground : AppColors.paper,
        foregroundColor: scheme.onSurface,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radius),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, AppDimensions.controlHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radius),
          ),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    );
  }
}
