/// Conflict badge widget for the Event Queue.
///
/// Displays a visual indicator showing whether a pending event
/// has a venue scheduling conflict or is clear to approve.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Badge that shows conflict status for an event.
///
/// - **Conflict**: Red warning with details and 15-min buffer callout.
/// - **Clear**: Green checkmark indicating venue is available.
class ConflictBadge extends StatelessWidget {
  /// Whether there is a conflict.
  final bool hasConflict;

  /// Conflict or success message from the engine.
  final String message;

  /// Whether the conflict is specifically due to the 15-minute buffer rule.
  final bool isBufferConflict;

  const ConflictBadge({
    super.key,
    required this.hasConflict,
    required this.message,
    this.isBufferConflict = false,
  });

  @override
  Widget build(BuildContext context) {
    if (hasConflict) {
      return _buildConflictBadge(context);
    }
    return _buildClearBadge(context);
  }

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
