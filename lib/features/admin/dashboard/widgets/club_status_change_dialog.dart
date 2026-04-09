/// Club Status Change Confirmation Dialog — FR 2.1.
///
/// Extracted from `club_registry_screen.dart` to reduce file size.
library;

import 'package:flutter/material.dart';

import 'package:clubso/core/theme/app_colors.dart';

/// Generic confirmation dialog for destructive club status changes.
///
/// Used for both Deactivate (reversible) and Dissolve (irreversible).
/// When [isDangerous] is true, an additional red warning banner is shown.
class ClubStatusChangeDialog extends StatelessWidget {
  const ClubStatusChangeDialog({
    super.key,
    required this.clubName,
    required this.action,
    required this.description,
    required this.confirmColor,
    required this.confirmIcon,
    required this.isDangerous,
  });

  final String clubName;
  final String action;
  final String description;
  final Color confirmColor;
  final IconData confirmIcon;
  final bool isDangerous;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(confirmIcon, color: confirmColor, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$action "$clubName"?',
              style: const TextStyle(fontSize: 17),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(description, style: const TextStyle(fontSize: 14)),

            if (isDangerous) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.25),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.danger,
                      size: 16,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'This action cannot be undone.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 13,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                ),
                const SizedBox(width: 5),
                Text(
                  'This action is logged in the audit trail.',
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: confirmColor,
            foregroundColor: AppColors.white,
          ),
          icon: Icon(confirmIcon, size: 16),
          label: Text(action),
        ),
      ],
    );
  }
}
