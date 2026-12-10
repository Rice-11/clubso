/// Shared colors, role helpers, and card wrapper for the club detail modal.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

const kDetailBg = AppColors.grey;
const kDetailCard = AppColors.white;
const kDetailCardHigh = AppColors.grey;
const kDetailDivider = AppColors.grey;
const kDetailText = AppColors.black;
const kDetailSubtext = AppColors.greyDark;
const kDetailBrand = AppColors.brand;
const kDetailBrandDark = AppColors.brandDark;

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

class ClubDetailCard extends StatelessWidget {
  const ClubDetailCard({
    super.key,
    required this.child,
    this.padding,
    this.expand = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  /// When true, stretches the card to fill its parent's height (use inside Expanded).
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
