/// Maintenance Screen — System Temporal Shutdown.
///
/// Full-screen lockout displayed to students when the Super Admin
/// activates the Global Kill-Switch. No navigation is possible.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Maintenance lockout screen for emergency shutdown.
///
/// Displays the suspension reason from the database and prevents
/// any navigation or interaction.
class MaintenanceScreen extends StatelessWidget {
  /// The reason for the emergency shutdown.
  final String reason;

  const MaintenanceScreen({super.key, this.reason = ''});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.black,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Warning Icon
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.danger,
                    size: 48,
                  ),
                ),

                const SizedBox(height: 28),

                // Title
                const Text(
                  'System Temporarily Suspended',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 12),

                // Subtitle
                Text(
                  'The CLUBSO platform has been placed in emergency lockdown '
                  'by a system administrator.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.white.withValues(alpha: 0.65),
                    height: 1.5,
                  ),
                ),

                // Reason (if provided)
                if (reason.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'REASON',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.danger.withValues(alpha: 0.8),
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          reason,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.white,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                // Footer
                Text(
                  'Services will resume once the situation is resolved.\n'
                  'Please check back later.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.white.withValues(alpha: 0.45),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
