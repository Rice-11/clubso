/// Club Detail Modal — shared design tokens and utilities.
///
/// Extracted from `club_detail_modal.dart` to reduce file size.
/// Light / Vercel-style theme: white surface, grey borders, dark text.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

// ── Design tokens (light theme) ───────────────────────────────────────────────

/// Modal background — light grey so white cards stand out.
const kDetailBg = AppColors.grey;

/// Card surface — white (pops against the grey background).
const kDetailCard = AppColors.white;

/// Slightly elevated surface (search inputs, inner event tile, avatar fallback).
const kDetailCardHigh = AppColors.grey;

/// Dividers / card borders.
const kDetailDivider = AppColors.grey;

/// Primary text.
const kDetailText = AppColors.black;

/// Secondary / subtitle text.
const kDetailSubtext = AppColors.greyDark;

/// Brand green accent — used sparingly.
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
  const ClubDetailCard({
    super.key,
    required this.child,
    this.padding,
    this.expand = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  /// When true the container fills its parent's height (use inside Expanded).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: expand ? double.infinity : null,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kDetailCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kDetailDivider),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: child,
    );
  }
}
