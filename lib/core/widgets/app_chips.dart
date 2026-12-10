/// Custom selection and filter chips used instead of Flutter's default chips.
library;

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

const _kFontFamily = 'PretendardVariable';
const _kDuration = Duration(milliseconds: 220);

/// Multi-select pill chip for choosing interests or skills.
class SelectionChip extends StatelessWidget {
  const SelectionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const _fontSize = 14.5;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1.0 : 0.0),
        duration: _kDuration,
        builder: (context, t, _) {
          final border = Color.lerp(AppColors.grey, AppColors.brand, t)!;
          final textColor =
              Color.lerp(AppColors.black, AppColors.brandDark, t)!;
          final weight = 400.0 + 200.0 * t;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border, width: 1.5),
            ),
            child: Stack(
              children: [
                // Invisible bold text keeps the width steady so the chip does not shift when selected.
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: [FontVariation('wght', 600)],
                    fontSize: _fontSize,
                    color: Colors.transparent,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: [FontVariation('wght', weight)],
                    fontSize: _fontSize,
                    color: textColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Toggleable filter chip for category bars.
class FilterChipDs extends StatelessWidget {
  const FilterChipDs({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.dark = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool dark;

  static const _fontSize = 13.0;
  static const _kPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 6);
  static const _kRadius = BorderRadius.all(Radius.circular(8));

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1.0 : 0.0),
        duration: _kDuration,
        builder: (context, t, _) {
          final borderColor = dark
              ? Color.lerp(
                  AppColors.greyDark.withValues(alpha: 0.6),
                  AppColors.brand,
                  t,
                )!
              : Color.lerp(AppColors.grey, AppColors.brand, t)!;

          final activeColor = dark ? AppColors.brand : AppColors.brandDark;
          final inactiveColor = dark ? AppColors.white : AppColors.black;
          final textColor = Color.lerp(inactiveColor, activeColor, t)!;
          final weight = 400.0 + 200.0 * t;

          return Container(
            padding: _kPadding,
            decoration: BoxDecoration(
              color: dark ? Colors.transparent : AppColors.white,
              borderRadius: _kRadius,
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Stack(
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: [FontVariation('wght', 600)],
                    fontSize: _fontSize,
                    color: Colors.transparent,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: [FontVariation('wght', weight)],
                    fontSize: _fontSize,
                    color: textColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
