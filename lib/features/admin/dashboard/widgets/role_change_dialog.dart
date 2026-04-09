/// Role Change Confirmation Dialog.
///
/// Extracted from `user_role_management_screen.dart` to reduce file size.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/user_directory_provider.dart';
import 'role_widgets.dart';

/// Confirmation dialog shown before changing a user's system role.
class RoleChangeDialog extends StatelessWidget {
  const RoleChangeDialog({
    super.key,
    required this.entry,
    required this.newRole,
  });

  final UserDirectoryEntry entry;
  final String newRole;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(
            Icons.manage_accounts_rounded,
            color: AppColors.warning,
            size: 26,
          ),
          const SizedBox(width: 10),
          const Text('Confirm Role Change'),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User summary
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        AppColors.brand.withValues(alpha: 0.15),
                    child: Text(
                      entry.displayName.isNotEmpty
                          ? entry.displayName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          entry.email,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Role change arrow
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                RoleBadge(role: entry.role),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    size: 20,
                  ),
                ),
                RoleBadge(role: newRole),
              ],
            ),

            const SizedBox(height: 16),

            // Warning note
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'This action is logged in the system audit trail and '
                    'takes effect immediately.',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.55),
                    ),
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
            backgroundColor: AppColors.warning,
            foregroundColor: AppColors.white,
          ),
          icon: const Icon(Icons.check_rounded, size: 18),
          label: const Text('Confirm Change'),
        ),
      ],
    );
  }
}
