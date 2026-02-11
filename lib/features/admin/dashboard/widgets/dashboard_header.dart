/// Dashboard Header Component.
///
/// Displays page title, emergency kill-switch, and admin badge.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/controllers/navigation_controller.dart';

/// Header for the admin dashboard with emergency lockdown.
class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({super.key});

  Future<void> _showEmergencyLockdownDialog(
    BuildContext context,
    WidgetRef ref,
    bool currentState,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;

    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: colorScheme.error,
          size: 48,
        ),
        title: Text(
          currentState
              ? 'Deactivate Emergency Lockdown?'
              : 'Activate Emergency Lockdown?',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              currentState
                  ? 'This will restore normal system operations.'
                  : 'This will immediately:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (!currentState) ...[
              const SizedBox(height: 12),
              _buildWarningItem(context, 'Suspend all student login access'),
              _buildWarningItem(context, 'Freeze all event check-ins'),
              _buildWarningItem(context, 'Lock club registration system'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'This is a critical security action. Only use in emergencies.',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(dashboardNavigationProvider.notifier)
                  .toggleEmergencyLockdown();
              Navigator.of(context).pop();

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      Icon(
                        currentState ? Icons.check_circle : Icons.lock,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          currentState
                              ? 'Emergency lockdown deactivated'
                              : 'Emergency lockdown activated',
                        ),
                      ),
                    ],
                  ),
                  backgroundColor: currentState
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: currentState
                  ? colorScheme.primary
                  : colorScheme.error,
            ),
            child: Text(currentState ? 'Deactivate' : 'Activate'),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningItem(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.circle, size: 6),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigationState = ref.watch(dashboardNavigationProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Page Title
          Text(
            navigationState.currentDestination.title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),

          const Spacer(),

          // Emergency Kill-Switch
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: navigationState.isEmergencyLockdownActive
                  ? colorScheme.errorContainer
                  : colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: navigationState.isEmergencyLockdownActive
                    ? colorScheme.error
                    : colorScheme.outline.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  navigationState.isEmergencyLockdownActive
                      ? Icons.emergency
                      : Icons.shield_outlined,
                  color: navigationState.isEmergencyLockdownActive
                      ? colorScheme.error
                      : colorScheme.onSurfaceVariant,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'EMERGENCY LOCKDOWN',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: navigationState.isEmergencyLockdownActive
                        ? colorScheme.error
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Switch(
                  value: navigationState.isEmergencyLockdownActive,
                  onChanged: (_) => _showEmergencyLockdownDialog(
                    context,
                    ref,
                    navigationState.isEmergencyLockdownActive,
                  ),
                  activeTrackColor: colorScheme.error.withValues(alpha: 0.7),
                ),
              ],
            ),
          ),

          const SizedBox(width: 24),

          // Admin Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.account_circle,
                  color: colorScheme.onPrimaryContainer,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'ADMIN',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
