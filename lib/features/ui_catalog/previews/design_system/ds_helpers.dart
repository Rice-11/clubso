/// Shared helpers for the CLUBSO design system preview screens.
///
/// Import this in every preview_*.dart file under design_system/.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Section header
// ─────────────────────────────────────────────────────────────────────────────

/// A section header with an uppercase title and optional bullet rules.
class DsSection extends StatelessWidget {
  const DsSection(this.title, {super.key, this.rules = const []});

  final String title;
  final List<String> rules;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 36, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: AppColors.greyDark,
            ),
          ),
          if (rules.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...rules.map(
              (r) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '· ',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 12,
                        color: AppColors.greyDark,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        r,
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 12,
                          color: AppColors.greyDark,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Surface strips (light + dark)
// ─────────────────────────────────────────────────────────────────────────────

/// Light surface strip — `AppColors.white` background with a thin border.
class DsLightSurface extends StatelessWidget {
  const DsLightSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _DsSurface(
      bg: AppColors.white,
      label: 'Light',
      labelColor: AppColors.greyDark,
      borderColor: AppColors.grey,
      child: child,
    );
  }
}

/// Dark surface strip — `AppColors.black` background.
class DsDarkSurface extends StatelessWidget {
  const DsDarkSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _DsSurface(
      bg: AppColors.black,
      label: 'Dark',
      labelColor: AppColors.greyDark,
      borderColor: Colors.transparent,
      child: child,
    );
  }
}

class _DsSurface extends StatelessWidget {
  const _DsSurface({
    required this.bg,
    required this.label,
    required this.labelColor,
    required this.borderColor,
    required this.child,
  });

  final Color bg;
  final String label;
  final Color labelColor;
  final Color borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
              color: labelColor.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Specimen — wraps a widget with a state label below
// ─────────────────────────────────────────────────────────────────────────────

class DsSpecimen extends StatelessWidget {
  const DsSpecimen({super.key, required this.label, required this.child, this.onDark = false});

  final String label;
  final Widget child;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: onDark
                ? AppColors.white.withValues(alpha: 0.4)
                : AppColors.greyDark.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Specimen row — wraps multiple specimens in a Wrap
// ─────────────────────────────────────────────────────────────────────────────

class DsSpecimenRow extends StatelessWidget {
  const DsSpecimenRow({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 16,
      crossAxisAlignment: WrapCrossAlignment.start,
      children: children,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Standard preview AppBar
// ─────────────────────────────────────────────────────────────────────────────

PreferredSizeWidget dsAppBar(String title) {
  return AppBar(
    title: Text(
      title,
      style: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.black,
      ),
    ),
    centerTitle: false,
    backgroundColor: AppColors.white,
    foregroundColor: AppColors.black,
    elevation: 0,
    scrolledUnderElevation: 0,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: Container(height: 1, color: AppColors.grey),
    ),
  );
}
