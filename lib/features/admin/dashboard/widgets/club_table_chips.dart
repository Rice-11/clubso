/// Club Table Badge Chips — Category and Status.
///
/// Extracted from `club_registry_screen.dart` to reduce file size.
library;

import 'package:flutter/material.dart';

import 'package:clubso/core/models/club_model.dart';
import 'package:clubso/core/theme/app_colors.dart';

/// Category badge chip for the data table.
class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    final color = _categoryColor(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        category,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  static Color _categoryColor(String category) {
    if (category == ClubCategory.academic.label) return AppColors.info;
    if (category == ClubCategory.sports.label) return AppColors.success;
    if (category == ClubCategory.arts.label) return AppColors.warning;
    if (category == ClubCategory.cultural.label) return AppColors.danger;
    return AppColors.brand;
  }
}

/// Status badge chip for the data table.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final statusEnum = ClubStatus.fromValue(status);
    final (Color color, String label, IconData? icon) = switch (statusEnum) {
      ClubStatus.active => (AppColors.success, statusEnum.label, null),
      ClubStatus.ghost => (
        AppColors.warning,
        statusEnum.label,
        Icons.visibility_off_rounded,
      ),
      ClubStatus.inactive => (AppColors.greyDark, statusEnum.label, null),
      ClubStatus.pending => (AppColors.warning, statusEnum.label, null),
      ClubStatus.suspended => (AppColors.danger, statusEnum.label, null),
      ClubStatus.dissolved => (AppColors.danger, statusEnum.label, null),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
