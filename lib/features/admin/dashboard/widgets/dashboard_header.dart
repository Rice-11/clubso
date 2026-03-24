/// Dashboard Header Component.
///
/// Displays page title, notification bell, emergency kill-switch, and admin badge.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/core/controllers/navigation_controller.dart';
import 'package:clubso/core/services/supabase_service.dart';
import '../providers/notification_providers.dart';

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
                        color: AppColors.white,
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
                      ? AppColors.success
                      : AppColors.danger,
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

  Future<void> _showLogoutDialog(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.danger, size: 22),
            SizedBox(width: 10),
            Text('Sign Out'),
          ],
        ),
        content: const Text(
          'You will be returned to the login screen. Any unsaved changes will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    // signOut() fires an AuthStateChange event that flows through the
    // router's _AuthRefreshNotifier → GoRouter re-evaluates redirect →
    // isAuthenticated == false → redirect to adminLogin automatically.
    await SupabaseService.signOut();
  }

  Widget _buildNotificationBell(BuildContext context, WidgetRef ref) {
    final asyncCount = ref.watch(unreadNotificationCountProvider);
    final colorScheme = Theme.of(context).colorScheme;

    final count = asyncCount.when(
      data: (c) => c,
      loading: () => 0,
      error: (_, _) => 0,
    );

    return IconButton(
      onPressed: () {
        // TODO: Open notification panel
      },
      tooltip: 'Notifications',
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(
          count > 99 ? '99+' : '$count',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
        ),
        backgroundColor: colorScheme.error,
        child: Icon(
          count > 0
              ? Icons.notifications_active_rounded
              : Icons.notifications_outlined,
          color: count > 0 ? colorScheme.error : colorScheme.onSurfaceVariant,
          size: 24,
        ),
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
                  ? AppColors.danger
                  : colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: navigationState.isEmergencyLockdownActive
                    ? AppColors.danger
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
                      ? AppColors.white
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
                        ? AppColors.white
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
                  activeTrackColor: AppColors.white.withValues(alpha: 0.4),
                  activeThumbColor: AppColors.white,
                  inactiveTrackColor: colorScheme.onSurface.withValues(alpha: 0.1),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),

          // Notification Bell
          _buildNotificationBell(context, ref),

          const SizedBox(width: 16),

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

          const SizedBox(width: 8),

          // Logout
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign out',
            color: AppColors.greyDark,
            onPressed: () => _showLogoutDialog(context),
          ),
        ],
      ),
    );
  }
}
