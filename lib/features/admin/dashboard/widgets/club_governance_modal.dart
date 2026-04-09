/// Governance Modal for at-risk clubs.
///
/// Allows the admin to change the club status (Mark as Ghost, Deactivate, Restore).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../analytics/providers/analytics_providers.dart';
import '../../analytics/providers/club_health_providers.dart';
import '../../club_registry/providers/providers.dart';
import '../../club_registry/services/club_management_service.dart';

class ClubGovernanceModal extends ConsumerStatefulWidget {
  final AtRiskClubData data;

  const ClubGovernanceModal({super.key, required this.data});

  @override
  ConsumerState<ClubGovernanceModal> createState() =>
      _ClubGovernanceModalState();
}

class _ClubGovernanceModalState extends ConsumerState<ClubGovernanceModal> {
  bool _isSubmitting = false;

  Future<void> _handleStatusUpdate(String action) async {
    setState(() => _isSubmitting = true);

    try {
      final service = ref.read(clubManagementServiceProvider);

      switch (action) {
        case 'ghost':
          await service.markAsGhost(widget.data.club.id, widget.data.club.name);
          break;
        case 'inactive':
          await service.deactivateClub(
            widget.data.club.id,
            widget.data.club.name,
          );
          break;
        case 'active':
          await service.restoreClub(widget.data.club.id, widget.data.club.name);
          break;
      }

      if (mounted) {
        // Refresh the providers so the dashboard updates.
        ref.invalidate(atRiskClubsProvider);
        ref.invalidate(adminClubListProvider);
        ref.invalidate(adminClubRegistryPageProvider);
        ref.invalidate(clubHealthProvider);
        ref.invalidate(analyticsDataProvider);

        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ Status for ${widget.data.club.name} updated successfully.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error updating status: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lastEventText = widget.data.lastEventDate != null
        ? DateFormat('dd MMM yyyy').format(widget.data.lastEventDate!)
        : 'No recorded events';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.gavel_rounded, color: AppColors.danger, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Club Governance',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Club Info Box
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.3,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.data.club.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.favorite_rounded,
                        size: 16,
                        color: AppColors.danger,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Health Score: ${widget.data.healthResult.displayScore}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.event_busy_rounded,
                        size: 16,
                        color: AppColors.greyDark,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Last Event: $lastEventText',
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            Text(
              'Select an appropriate sanction or action for this club based on its prolonged inactivity:',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),

            // Action Buttons
            _buildActionButton(
              context: context,
              icon: Icons.visibility_off_rounded,
              label: 'Mark as Ghost',
              description:
                  'Club is being monitored for 30 days due to inactivity.',
              color: AppColors.warning,
              onTap: _isSubmitting ? null : () => _handleStatusUpdate('ghost'),
            ),
            const SizedBox(height: 12),
            _buildActionButton(
              context: context,
              icon: Icons.block_rounded,
              label: 'Deactivate',
              description: 'Club is temporarily suspended from booking venues.',
              color: AppColors.danger,
              onTap: _isSubmitting
                  ? null
                  : () => _handleStatusUpdate('inactive'),
            ),
            const SizedBox(height: 12),
            _buildActionButton(
              context: context,
              icon: Icons.settings_backup_restore_rounded,
              label: 'Restore',
              description:
                  'Reset the club to active if they provide valid justification.',
              color: AppColors.success,
              onTap: _isSubmitting ? null : () => _handleStatusUpdate('active'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String description,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: color.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(12),
          color: color.withValues(alpha: 0.05),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap == null && _isSubmitting)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
      ),
    );
  }
}
