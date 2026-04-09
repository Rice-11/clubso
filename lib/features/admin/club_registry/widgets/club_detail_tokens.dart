/// Club Detail Modal — shared design tokens and utilities.
///
/// Extracted from `club_detail_modal.dart` to reduce file size.
/// All raw Color(0xFF...) values migrated to AppColors.* constants.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

// ── Design tokens (mapped to AppColors) ──────────────────────────────────────

/// Dark background matching the admin dashboard.
const kDetailBg = AppColors.black;

/// Slightly elevated card surface.
const kDetailCard = AppColors.surfaceDark;

/// Elevated card surface (lighter).
const kDetailCardHigh = AppColors.surfaceDarkHigh;

/// Dividers / subtle borders.
const kDetailDivider = AppColors.dividerDark;

/// Primary text.
const kDetailText = AppColors.white;

/// Secondary / subtitle text.
const kDetailSubtext = AppColors.textMutedDark;

/// Brand green accent.
const kDetailBrand = AppColors.brand;
const kDetailBrandDark = AppColors.brandDark;

// ── Helper functions ─────────────────────────────────────────────────────────

/// Role priority: president=0, treasurer=1, secretary=2, officer=3, member=4.
int rolePriority(String? role) => switch (role?.toLowerCase()) {
  'president' => 0,
  'treasurer' => 1,
  'secretary' => 2,
  'officer' => 3,
  _ => 4,
};

String formatRole(String role) => switch (role.toLowerCase()) {
  'president' => 'President',
  'treasurer' => 'Treasurer',
  'secretary' => 'Secretary',
  'officer' => 'Officer',
  'member' => 'Member',
  _ => role[0].toUpperCase() + role.substring(1),
};

// ── Shared card container ────────────────────────────────────────────────────

/// Shared container widget for all cards in the club detail modal.
class ClubDetailCard extends StatelessWidget {
  const ClubDetailCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kDetailCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kDetailDivider.withValues(alpha: 0.6)),
      ),
      child: child,
    );
  }
}
