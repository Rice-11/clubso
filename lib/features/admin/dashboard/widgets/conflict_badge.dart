/// Conflict badge widget for the Event Queue.
///
/// Displays a visual indicator showing whether a pending event
/// has a venue scheduling conflict, a lockdown flag, or is clear to approve.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Badge that shows conflict status for an event.
///
/// Rendering priority (highest first):
/// 1. **Venue Locked** (amber): venue is under maintenance lockdown.
/// 2. **Conflict** (red): scheduling overlap or buffer violation.
/// 3. **Clear** (green): venue available, ready to approve.
class ConflictBadge extends StatelessWidget {
  /// Whether there is any conflict (scheduling or lockdown).
  final bool hasConflict;

  /// Conflict or success message from the engine.
  final String message;

  /// Whether the conflict is specifically due to the 15-minute buffer rule.
  final bool isBufferConflict;

  /// Whether the conflict is because the venue is under maintenance lockdown.
  ///
  /// When true, renders an amber maintenance badge regardless of [isBufferConflict].
  final bool isVenueLocked;

  const ConflictBadge({
    super.key,
    required this.hasConflict,
    required this.message,
    this.isBufferConflict = false,
    this.isVenueLocked = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isVenueLocked) return _buildMaintenanceBadge(context);
    if (hasConflict) return _buildConflictBadge(context);
    return _buildClearBadge(context);
  }

  // ── Amber — venue under maintenance lockdown ────────────────────────────

  Widget _buildMaintenanceBadge(BuildContext context) {
    // Strip the internal sentinel prefix before displaying.
    final displayMessage = message.startsWith('VENUE_LOCKED:')
        ? message.substring('VENUE_LOCKED:'.length).trim()
        : message;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.construction_rounded,
                  color: AppColors.warning,
                  size: 14,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Venue Under Maintenance/Lockdown',
                style: TextStyle(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            displayMessage,
            style: TextStyle(
              color: AppColors.black.withValues(alpha: 0.7),
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: AppColors.warning,
                  size: 12,
                ),
                const SizedBox(width: 4),
                Text(
                  'Admin must unlock this venue before approving',
                  style: TextStyle(
                    color: AppColors.warning.withValues(alpha: 0.9),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Red — scheduling conflict ─────────────────────────────────────────────

  Widget _buildConflictBadge(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.danger.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.danger,
                  size: 14,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Conflict Detected',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(
              color: AppColors.black.withValues(alpha: 0.7),
              fontSize: 12,
              height: 1.5,
              fontWeight: FontWeight.w400,
            ),
          ),
          if (isBufferConflict) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    color: AppColors.warning,
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '15-minute buffer requirement',
                    style: TextStyle(
                      color: AppColors.warning.withValues(alpha: 0.9),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Green — venue available ───────────────────────────────────────────────

  Widget _buildClearBadge(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: AppColors.success,
              size: 14,
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'Venue Available',
            style: TextStyle(
              color: AppColors.success,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              letterSpacing: 0.2,
            ),
          ),
          const Spacer(),
          Text(
            'Ready to approve',
            style: TextStyle(
              color: AppColors.success.withValues(alpha: 0.6),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
