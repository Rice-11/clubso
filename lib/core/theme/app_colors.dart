/// App color palette. Never use pure #FFFFFF or #000000 anywhere.
library;

import 'package:flutter/material.dart';

abstract final class AppColors {
  /// Primary brand green — use sparingly so it feels subtle, not loud.
  static const Color brand = Color(0xFF8AB8A0);

  static const Color brandDark = Color(0xFF6B9B7E);

  static const Color brandLight = Color(0xFFB5DECA);

  /// Off-white used everywhere instead of #FFFFFF.
  static const Color white = Color(0xFFF8F9FA);

  /// Off-black used everywhere instead of #000000.
  static const Color black = Color(0xFF2D3436);

  static const Color grey = Color(0xFFE8EAED);

  static const Color greyDark = Color(0xFF636E72);

  static const Color danger = Color(0xFFE74C3C);

  /// Keep separate from brand green.
  static const Color info = Color(0xFF658BD6);

  static const Color success = Color(0xFF27AE60);

  static const Color warning = Color(0xFFF39C12);

  static const Color award = Color(0xFFF4B942);

  static const Color backgroundLight = white;

  static const Color surfaceLight = white;

  static const Color textPrimaryLight = black;
  static const Color textSecondaryLight = greyDark;

  static const Color dividerLight = grey;

  static const Color backgroundDark = black;

  static const Color surfaceDark = Color(0xFF3D4448);

  static const Color surfaceDarkHigh = Color(0xFF464D52);

  static const Color textPrimaryDark = white;
  static const Color textSecondaryDark = grey;

  static const Color textMutedDark = Color(0xFFB2BEC3);

  static const Color dividerDark = Color(0xFF4A5154);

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
    // Stop Material 3 from tinting elevated cards green.
    surfaceTint: Colors.transparent,
    // Override Material 3's default purple-grey for secondary text and icons.
    onSurfaceVariant: greyDark,
    // Override Material 3's default purple-grey for borders and dividers.
    outline: grey,
    outlineVariant: grey,
  );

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
    // Stop Material 3 from tinting elevated cards green.
    surfaceTint: Colors.transparent,
    onSurfaceVariant: grey,
    outline: dividerDark,
    outlineVariant: dividerDark,
  );
}
