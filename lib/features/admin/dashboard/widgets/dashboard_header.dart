/// Dashboard Header Component.
///
/// Displays page title, notification bell, emergency kill-switch, and admin badge.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/core/controllers/navigation_controller.dart';
import 'package:clubso/core/services/supabase_service.dart';
import '../models/admin_notification_model.dart';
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
        showDialog(
          context: context,
          builder: (context) => Dialog(
            insetPadding: EdgeInsets.zero,
            backgroundColor: const Color(0xFF1B2B29),
            child: SizedBox(
              width: 400,
              height: double.infinity,
              child: Scaffold(
                backgroundColor: const Color(0xFF1B2B29),
                appBar: AppBar(
                  backgroundColor: const Color(0xFF1B2B29),
                  foregroundColor: AppColors.white,
                  title: const Text('Notifications'),
                  centerTitle: true,
                  automaticallyImplyLeading: false,
                  leading: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  elevation: 0,
                  surfaceTintColor: Colors.transparent,
                ),
                body: const _NotificationPanelContent(),
              ),
            ),
          ),
        );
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

// ── Notification Panel Content ─────────────────────────────────────

/// Content widget for the notification panel dialog.
class _NotificationPanelContent extends ConsumerWidget {
  const _NotificationPanelContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(adminNotificationsProvider);

    return notificationsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: AppColors.danger,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load notifications',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.white,
              ),
            ),
          ],
        ),
      ),
      data: (notifications) => notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_none_rounded,
                    size: 48,
                    color: AppColors.white.withValues(alpha: 0.4),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No notifications',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You\'re all caught up!',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: notifications.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: AppColors.white.withValues(alpha: 0.1),
              ),
              itemBuilder: (context, index) {
                final notification = notifications[index];
                return _NotificationItemTile(notification: notification);
              },
            ),
    );
  }
}

/// Individual notification item tile.
class _NotificationItemTile extends ConsumerWidget {
  const _NotificationItemTile({required this.notification});

  final AdminNotificationModel notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(notificationControllerProvider);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      tileColor: notification.isRead
          ? null
          : AppColors.brandDark.withValues(alpha: 0.2),
      leading: SizedBox(
        width: 48,
        child: Center(
          child: _buildIcon(notification.type),
        ),
      ),
      title: Text(
        notification.title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: notification.isRead ? FontWeight.w500 : FontWeight.w600,
          color: AppColors.white,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 4),
          Text(
            notification.body,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _formatTime(notification.createdAt),
            style: TextStyle(
              fontSize: 11,
              color: AppColors.white.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
      trailing: PopupMenuButton(
        itemBuilder: (context) => [
          PopupMenuItem(
            child: Row(
              children: [
                Icon(
                  notification.isRead ? Icons.mail_outline : Icons.mail,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(notification.isRead ? 'Mark unread' : 'Mark as read'),
              ],
            ),
            onTap: () {
              controller.markAsRead(notification.id);
            },
          ),
          PopupMenuItem(
            child: Row(
              children: [
                const Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Delete',
                  style: TextStyle(color: AppColors.danger),
                ),
              ],
            ),
            onTap: () {
              controller.deleteNotification(notification.id);
            },
          ),
        ],
      ),
      onTap: () {
        if (!notification.isRead) {
          controller.markAsRead(notification.id);
        }
      },
    );
  }

  Widget _buildIcon(AdminNotificationType type) {
    final iconData = switch (type) {
      AdminNotificationType.conflictAlert => Icons.warning_rounded,
      AdminNotificationType.healthWarning => Icons.health_and_safety_rounded,
      AdminNotificationType.eventPending => Icons.event_rounded,
      AdminNotificationType.clubPending => Icons.groups_rounded,
      AdminNotificationType.contentModeration => Icons.flag_rounded,
      AdminNotificationType.info => Icons.info_rounded,
    };

    final color = switch (type) {
      AdminNotificationType.conflictAlert => AppColors.danger,
      AdminNotificationType.healthWarning => AppColors.warning,
      AdminNotificationType.eventPending => AppColors.brand,
      AdminNotificationType.clubPending => AppColors.brand,
      AdminNotificationType.contentModeration => AppColors.danger,
      AdminNotificationType.info => AppColors.white.withValues(alpha: 0.6),
    };

    return Icon(iconData, color: color, size: 24);
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return DateFormat('MMM d').format(dateTime);
    }
  }
}
