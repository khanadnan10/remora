import 'package:flutter/material.dart';

/// Uber Rides-inspired dark-mode color tokens for Remora.
///
/// Pure black canvas (`#000000`), elevated charcoal surfaces, crisp white
/// primary actions, and restrained Uber Blue (`#276EF1`) for progress/focus.
abstract final class AppColors {
  static const Color background = Color(0xFF000000);
  static const Color surface = Color(0xFF141414);
  static const Color surfaceContainer = Color(0xFF1F1F1F);
  static const Color surfaceContainerHigh = Color(0xFF2B2B2B);
  static const Color outline = Color(0xFF333333);

  static const Color primary = Color(0xFFFFFFFF);
  static const Color onPrimary = Color(0xFF000000);
  static const Color accentBlue = Color(0xFF276EF1);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA6A6A6);

  static const Color error = Color(0xFFE11900);
  static const Color success = Color(0xFF05944F);
  static const Color warning = Color(0xFFFFC043);

  // Physical-remote functional accents (used sparingly for key recognition).
  static const Color powerRed = Color(0xFFE11900);
  static const Color recordRed = Color(0xFFE11900);
  static const Color dotRed = Color(0xFFE11900);
  static const Color dotYellow = Color(0xFFFFC043);
  static const Color dotBlue = Color(0xFF276EF1);
  static const Color assistantBlue = Color(0xFF4285F4);
  static const Color assistantRed = Color(0xFFEA4335);
  static const Color assistantYellow = Color(0xFFFBBC05);
  static const Color assistantGreen = Color(0xFF34A853);
}
