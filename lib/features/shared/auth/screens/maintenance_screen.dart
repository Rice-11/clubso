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

  /// Optional emergency type (e.g. security, fire, pandemic).
  final String? emergencyType;

  const MaintenanceScreen({super.key, this.reason = '', this.emergencyType});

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
                  'Emergency Lockdown Active',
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
                  'Campus lockdown has been activated by university management. '
                  'Please move to the nearest safe gathering zone immediately.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.white.withValues(alpha: 0.65),
                    height: 1.5,
                  ),
                ),

                if (emergencyType != null &&
                    emergencyType!.trim().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      emergencyType!.trim().toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.danger.withValues(alpha: 0.95),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],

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
                          'OFFICIAL MESSAGE',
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

                const SizedBox(height: 20),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.15),
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InstructionRow(
                        icon: Icons.location_on_outlined,
                        text: 'Proceed to a designated safe gathering zone.',
                      ),
                      SizedBox(height: 8),
                      _InstructionRow(
                        icon: Icons.record_voice_over_outlined,
                        text:
                            'Follow instructions from university emergency staff.',
                      ),
                      SizedBox(height: 8),
                      _InstructionRow(
                        icon: Icons.event_busy_outlined,
                        text: 'All events scheduled for today are cancelled.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 26),

                // Footer
                Text(
                  'Access will resume once the emergency is cleared.',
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

class _InstructionRow extends StatelessWidget {
  const _InstructionRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.white.withValues(alpha: 0.9)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.white.withValues(alpha: 0.92),
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
