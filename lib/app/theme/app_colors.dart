import 'package:flutter/material.dart';

/// Semantic color tokens for Remora's dark Material 3 UI.
///
/// Follows the charcoal/near-black palette from `DESIGN_SYSTEM.md` and
/// `design/remora_ui.png` without gradients or neon effects.
abstract final class AppColors {
  static const Color background = Color(0xFF121214);
  static const Color surface = Color(0xFF1C1C1F);
  static const Color surfaceContainer = Color(0xFF242428);
  static const Color surfaceContainerHigh = Color(0xFF2E2E33);
  static const Color outline = Color(0xFF3A3A40);

  static const Color primary = Color(0xFF6EA8FE);
  static const Color onPrimary = Color(0xFF0A192F);

  static const Color textPrimary = Color(0xFFF2F2F7);
  static const Color textSecondary = Color(0xFF9E9EA7);

  static const Color error = Color(0xFFE53935);
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFBC02D);

  // Physical-remote functional accents (used sparingly for key recognition).
  static const Color powerRed = Color(0xFFE53935);
  static const Color recordRed = Color(0xFFE53935);
  static const Color dotRed = Color(0xFFE53935);
  static const Color dotYellow = Color(0xFFFBC02D);
  static const Color dotBlue = Color(0xFF42A5F5);
  static const Color assistantBlue = Color(0xFF4285F4);
  static const Color assistantRed = Color(0xFFEA4335);
  static const Color assistantYellow = Color(0xFFFBBC05);
  static const Color assistantGreen = Color(0xFF34A853);
}
