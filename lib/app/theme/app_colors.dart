import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF1E8E4E);
  static const Color secondary = Color(0xFF5CB97F);

  // Base
  static const Color background = Color(0xFFF4FAF6);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF202638);
  static const Color grey = Color(0xFF858585);
  static const Color red = Color(0xFFE53935);

  // Brand tints
  static const Color primaryLight = Color(0xFFE3F4EA);
  static const Color primaryDark = Color(0xFF146B39);

  // Surfaces and lines
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFDDEBE2);
  static const Color divider = Color(0xFFE9F2EC);
  static const Color shimmerBase = Color(0xFFE6F0E9);
  static const Color shimmerHighlight = Color(0xFFF6FBF8);

  // Text
  static const Color textPrimary = black;
  static const Color textSecondary = Color(0xFF5B6478);
  static const Color textHint = grey;

  // Status
  static const Color success = Color(0xFF2E9E6B);
  static const Color successLight = Color(0xFFE4F5EC);
  static const Color warning = Color(0xFFF2A33A);
  static const Color warningLight = Color(0xFFFFF3E0);
  static const Color error = red;
  static const Color errorLight = Color(0xFFFDEAEA);
  static const Color info = Color(0xFF3B82D6);
  static const Color infoLight = Color(0xFFE5F0FC);

  // Commerce accents
  static const Color rating = Color(0xFFFFB400);
  static const Color discount = Color(0xFFE53935);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryDark, primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Soft shadow
  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: primary.withValues(alpha: 0.08),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];
}
