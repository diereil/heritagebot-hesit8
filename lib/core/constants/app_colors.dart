import 'package:flutter/material.dart';

/// HeritageBot's production UI palette.
///
/// The system intentionally stays inside one warm heritage family:
/// espresso brown, cocoa, bronze/gold and warm cream. Existing color names
/// are preserved so the rest of the app keeps working without logic changes.
class AppColors {
  AppColors._();

  // Main brown system surfaces.
  static const bg = Color(0xFFF9F3EC);
  static const surface = Color(0xFFFFFAF5);
  static const card = Color(0xFFFFFDFC);
  static const surfaceMuted = Color(0xFFF1DFD0);
  static const surfaceRaised = Color(0xFFE9D0B9);

  // Brand / heritage accents.
  static const brown = Color(0xFF814422);
  static const deepBrown = Color(0xFF27150F);
  static const clay = Color(0xFFA6633D);
  static const gold = Color(0xFFD5A75E);

  // Typography / separators.
  static const textPrimary = Color(0xFF2C1B15);
  static const textMuted = Color(0xFF715746);
  static const line = Color(0xFFE0C9B5);
  static const warmWhite = Color(0xFFFFF7ED);

  // Status colors are deliberately muted so the brown identity stays dominant.
  static const success = Color(0xFF2B7D59);
  static const danger = Color(0xFFB74D4D);
  static const info = Color(0xFF6D685C);
}
