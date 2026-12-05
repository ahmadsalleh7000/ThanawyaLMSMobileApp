import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF2563EB);
  static const navy = Color(0xFF10243F);
  static const teal = Color(0xFF16746A);
  static const paper = Color(0xFFF7F6EF);
  static const ink = Color(0xFF132238);
  static const border = Color(0xFFDCE3E8);
  static const error = Color(0xFFB42318);
  static const darkPrimary = Color(0xFF3794FF);
  static const darkSurface = Color(0xFF252526);
  static const darkBackground = Color(0xFF1E1E1E);
  static const darkText = Color(0xFFD4D4D4);
  static const darkTeal = Color(0xFF4EC9B0);
  static const darkError = Color(0xFFF87171);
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
  static const formMaxWidth = 560.0;
  static const tabletBreakpoint = 600.0;
  static const radius = 16.0;
  static const controlHeight = 48.0;
  static const brandSize = 72.0;
  static const statusIconSize = 40.0;
  static const arabicLineHeight = 1.8;
  static const latinLineHeight = 1.5;
}
