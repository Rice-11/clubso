/// CLUBSO Color Palette
///
/// ⚠️ IMPORTANT: Do NOT use #FFFFFF or #000000 anywhere in this app.
/// Use the colors defined here for consistency.
///
/// Color Guidelines:
/// - Brand: Use sparingly (Vercel-style) - present but not attention-seeking
/// - Danger: Red for destructive actions, alerts, errors
/// - Info: Blue for informational UI (not next to green elements)
/// - Award: Gold for badges, achievements, celebrations
library;

import 'package:flutter/material.dart';

/// CLUBSO color palette.
///
/// Usage:
/// ```dart
/// Container(color: AppColors.brand)
/// Container(color: AppColors.background)
/// ```
abstract final class AppColors {
  // ============================================================
  // Brand Colors (Sage Green Family)
  // ============================================================

  /// Primary brand color - sage/mint green.
  /// Use sparingly. Present but not attention-seeking.
  static const Color brand = Color(0xFF8AB8A0);

  /// Darker green for hover states, active indicators, links.
  static const Color brandDark = Color(0xFF6B9B7E);

  /// Light brand tint for subtle backgrounds.
  static const Color brandLight = Color(0xFFB5DECA);

  // ============================================================
  // Base Colors (NOT #FFFFFF or #000000)
  // ============================================================

  /// Main white - use instead of #FFFFFF.
  static const Color white = Color(0xFFF8F9FA);

  /// Main black - use instead of #000000.
  static const Color black = Color(0xFF2D3436);

  /// Grey for borders, dividers, disabled states.
  static const Color grey = Color(0xFFE8EAED);

  /// Darker grey for secondary text.
  static const Color greyDark = Color(0xFF636E72);

  // ============================================================
  // Semantic Colors
  // ============================================================

  /// Danger/error/destructive actions.
  static const Color danger = Color(0xFFE74C3C);

  /// Info/non-alarming feedback - keep separate from brand green.
  static const Color info = Color(0xFF658BD6);

  /// Success - for confirmations, checkmarks.
  static const Color success = Color(0xFF27AE60);

  /// Warning - for caution states.
  static const Color warning = Color(0xFFF39C12);

  /// Award/badge/achievement - celebratory gold.
  static const Color award = Color(0xFFF4B942);

  // ============================================================
  // Light Theme Colors
  // ============================================================

  /// Light theme background.
  static const Color backgroundLight = white;

  /// Light theme surface (cards, sheets).
  static const Color surfaceLight = white;

  /// Light theme text.
  static const Color textPrimaryLight = black;
  static const Color textSecondaryLight = greyDark;

  /// Light theme divider.
  static const Color dividerLight = grey;

  // ============================================================
  // Dark Theme Colors
  // ============================================================

  /// Dark theme background.
  static const Color backgroundDark = black;

  /// Dark theme surface (cards, sheets).
  static const Color surfaceDark = Color(0xFF3D4448);

  /// Elevated dark surface (lighter than surfaceDark).
  static const Color surfaceDarkHigh = Color(0xFF464D52);

  /// Dark theme text.
  static const Color textPrimaryDark = white;
  static const Color textSecondaryDark = grey;

  /// Muted secondary text on dark surfaces.
  static const Color textMutedDark = Color(0xFFB2BEC3);

  /// Dark theme divider.
  static const Color dividerDark = Color(0xFF4A5154);

  // ============================================================
  // Color Schemes for ThemeData
  // ============================================================

  /// Light theme color scheme.
  static ColorScheme get lightScheme => ColorScheme.light(
    primary: brand,
    primaryContainer: brandLight,
    secondary: info,
    surface: surfaceLight,
    error: danger,
    onPrimary: black,
    onSecondary: white,
    onSurface: textPrimaryLight,
    onError: white,
    // Suppress M3 tonal elevation tinting on all surfaces. Without this,
    // M3 blends the primary (brand green) into every elevated surface at
    // runtime, overriding the AppColors palette values.
    surfaceTint: Colors.transparent,
    // M3 uses onSurfaceVariant for secondary text/icons in many widgets.
    // Without an explicit value it falls back to M3's baseline purple-grey.
    onSurfaceVariant: greyDark,
    // M3 uses outline/outlineVariant for borders and dividers.
    // Default is a purple-grey from the M3 baseline palette.
    outline: grey,
    outlineVariant: grey,
  );

  /// Dark theme color scheme.
  static ColorScheme get darkScheme => ColorScheme.dark(
    primary: brand,
    primaryContainer: brandDark,
    secondary: info,
    surface: surfaceDark,
    error: danger,
    onPrimary: black,
    onSecondary: white,
    onSurface: textPrimaryDark,
    onError: white,
    // Same tint suppression for dark mode.
    surfaceTint: Colors.transparent,
    onSurfaceVariant: grey,
    outline: dividerDark,
    outlineVariant: dividerDark,
  );
}
