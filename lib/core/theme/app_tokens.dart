import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF2563EB);
  static const navy = Color(0xFF10243F);
  static const teal = Color(0xFF16746A);
  static const paper = Color(0xFFF7F6EF);
  static const ink = Color(0xFF132238);
  static const border = Color(0xFFDCE3E8);
  static const error = Color(0xFFB42318);
  static const success = Color(0xFF15803D);
  static const amber = Color(0xFFB45309);
  static const darkPrimary = Color(0xFF3794FF);
  static const darkSurface = Color(0xFF252526);
  static const darkBackground = Color(0xFF1E1E1E);
  static const darkText = Color(0xFFD4D4D4);
  static const darkTeal = Color(0xFF4EC9B0);
  static const darkError = Color(0xFFF87171);
  static const darkSuccess = Color(0xFF4ADE80);
  static const darkAmber = Color(0xFFFBBF24);

  /// Course covers without artwork get a stable hue pair from their id.
  static const coverPairs = [
    (Color(0xFF1D4ED8), Color(0xFF0E7490)),
    (Color(0xFF0F766E), Color(0xFF15803D)),
    (Color(0xFF7C3AED), Color(0xFF2563EB)),
    (Color(0xFFB45309), Color(0xFFBE123C)),
    (Color(0xFF10243F), Color(0xFF2563EB)),
  ];

  static (Color, Color) coverFor(String id) =>
      coverPairs[id.codeUnits.fold<int>(0, (sum, unit) => sum + unit) %
          coverPairs.length];
}

/// Semantic accents that Material's ColorScheme does not name.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.success,
    required this.streak,
    required this.heroStart,
    required this.heroEnd,
  });

  static const light = AppPalette(
    success: AppColors.success,
    streak: AppColors.amber,
    heroStart: AppColors.navy,
    heroEnd: AppColors.primary,
  );
  static const dark = AppPalette(
    success: AppColors.darkSuccess,
    streak: AppColors.darkAmber,
    heroStart: Color(0xFF0B1A2E),
    heroEnd: Color(0xFF1D4ED8),
  );

  final Color success;
  final Color streak;
  final Color heroStart;
  final Color heroEnd;

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? light;

  @override
  AppPalette copyWith({
    Color? success,
    Color? streak,
    Color? heroStart,
    Color? heroEnd,
  }) => AppPalette(
    success: success ?? this.success,
    streak: streak ?? this.streak,
    heroStart: heroStart ?? this.heroStart,
    heroEnd: heroEnd ?? this.heroEnd,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) => other == null
      ? this
      : AppPalette(
          success: Color.lerp(success, other.success, t)!,
          streak: Color.lerp(streak, other.streak, t)!,
          heroStart: Color.lerp(heroStart, other.heroStart, t)!,
          heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
        );
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

abstract final class AppDimensions {
  static const contentMaxWidth = 960.0;
  static const readingMaxWidth = 720.0;
  static const formMaxWidth = 560.0;
  static const tabletBreakpoint = 600.0;
  static const expandedBreakpoint = 900.0;
  static const radius = 16.0;
  static const radiusLarge = 24.0;
  static const controlHeight = 48.0;
  static const brandSize = 72.0;
  static const statusIconSize = 40.0;
  static const coverHeight = 132.0;
  static const arabicLineHeight = 1.8;
  static const latinLineHeight = 1.5;
}

abstract final class AppMotion {
  static const short = Duration(milliseconds: 200);
  static const medium = Duration(milliseconds: 350);

  /// Honors the platform "reduce motion" accessibility setting.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
