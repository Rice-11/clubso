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
import 'governance_action_dialog.dart';

class ClubGovernanceModal extends ConsumerStatefulWidget {
  final AtRiskClubData data;

  const ClubGovernanceModal({super.key, required this.data});

  @override
  ConsumerState<ClubGovernanceModal> createState() =>
      _ClubGovernanceModalState();
}

class _ClubGovernanceModalState extends ConsumerState<ClubGovernanceModal> {
  static const Set<String> _sanctionedStatuses = {
    'inactive',
    'ghost',
    'suspended',
  };

  bool _isSubmitting = false;

  Future<void> _handleAction(String action) async {
    var shouldResetSubmitting = true;
    setState(() => _isSubmitting = true);

    // Capture navigator & messenger BEFORE any async gap so we never
    // access BuildContext after the widget might be unmounted.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final service = ref.read(clubManagementServiceProvider);
      final club = widget.data.club;

      switch (action) {
        case 'recovery_plan':
          final input = await showGovernanceReasonDeadlineDialog(
            context: context,
            clubName: club.name,
            title: 'Create recovery plan',
            subtitle:
                'Capture a practical plan and deadline for this active low-health club.',
            confirmLabel: 'Save Plan',
            confirmColor: AppColors.brand,
          );
          if (input == null || !mounted) return;
          await service.createRecoveryPlan(
            clubId: club.id,
            clubName: club.name,
            reason: input.reason,
            recoveryDeadline: input.recoveryDeadline,
          );
          break;
        case 'monitor':
          await service.acknowledgeAndMonitor(
            clubId: club.id,
            clubName: club.name,
          );
          break;
        case 'active':
          final input = await showGovernanceReasonDeadlineDialog(
            context: context,
            clubName: club.name,
            title: 'Restore club',
            subtitle:
                'Restore is only valid for sanctioned clubs. '
                'Provide reason and deadline for accountability.',
            confirmLabel: 'Restore',
            confirmColor: AppColors.success,
            reasonLabel: 'Restore reason',
          );
          if (input == null || !mounted) return;
          await service.restoreClub(
            clubId: club.id,
            clubName: club.name,
            restoreReason: input.reason,
            recoveryDeadline: input.recoveryDeadline,
          );
          break;
      }

      if (!mounted) return;

      final container = ProviderScope.containerOf(context, listen: false);
      final message = switch (action) {
        'recovery_plan' => 'Recovery plan saved for ${club.name}.',
        'monitor'       => 'Monitoring acknowledged for ${club.name}.',
        'active'        => '${club.name} restored to active status.',
        _               => 'Status for ${club.name} updated.',
      };

      shouldResetSubmitting = false;

      // Pop the modal first so its widget tree is fully removed before
      // Riverpod invalidations fire — prevents _dependents.isEmpty assertion.
      navigator.pop();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        container.invalidate(atRiskClubsProvider);
        container.invalidate(sanctionedClubsProvider);
        container.invalidate(clubRestoreFollowUpsProvider);
        container.invalidate(adminClubListProvider);
        container.invalidate(adminClubRegistryPageProvider);
        container.invalidate(clubHealthProvider);
        container.invalidate(analyticsDataProvider);

        // Show snackbar after the frame so the messenger belongs to a live route.
        messenger.showSnackBar(
          SnackBar(
            content: Text('✅ $message'),
            backgroundColor: AppColors.success,
          ),
        );
      });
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
      if (mounted && shouldResetSubmitting) {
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
              _sanctionedStatuses.contains(
                    widget.data.club.status.toLowerCase(),
                  )
                  ? 'This club is currently sanctioned. Restore requires reason and deadline.'
                  : 'This club is active but at-risk. Create a recovery workflow instead of restoring.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),

            if (_sanctionedStatuses.contains(
              widget.data.club.status.toLowerCase(),
            ))
              _buildActionButton(
                context: context,
                icon: Icons.settings_backup_restore_rounded,
                label: 'Restore to Active',
                description:
                    'Restore sanctioned club with a required reason and recovery deadline.',
                color: AppColors.success,
                onTap: _isSubmitting ? null : () => _handleAction('active'),
              )
            else ...[
              _buildActionButton(
                context: context,
                icon: Icons.assignment_turned_in_rounded,
                label: 'Create Recovery Plan',
                description:
                    'Set concrete remediation steps and a recovery deadline.',
                color: AppColors.brand,
                onTap: _isSubmitting
                    ? null
                    : () => _handleAction('recovery_plan'),
              ),
              const SizedBox(height: 12),
              _buildActionButton(
                context: context,
                icon: Icons.visibility_rounded,
                label: 'Acknowledge & Monitor',
                description:
                    'Keep status unchanged and track the club for follow-up.',
                color: AppColors.info,
                onTap: _isSubmitting ? null : () => _handleAction('monitor'),
              ),
            ],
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
