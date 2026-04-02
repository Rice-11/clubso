/// Admin Notification Panel — Side drawer for notifications.
///
/// Displays all notifications (read + unread) for the current admin.
/// Scoped by university_id and admin_id.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../models/admin_notification_model.dart';
import '../providers/notification_providers.dart';

/// Notification panel drawer.
class NotificationPanel extends ConsumerWidget {
  const NotificationPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(adminNotificationsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: notificationsAsync.when(
        loading: () => Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            centerTitle: true,
            automaticallyImplyLeading: false,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: const Center(child: CircularProgressIndicator()),
        ),
        error: (err, st) => Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            automaticallyImplyLeading: false,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Failed to load notifications',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
        data: (notifications) => Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            centerTitle: true,
            automaticallyImplyLeading: false,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              if (notifications.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.done_all),
                  tooltip: 'Mark all as read',
                  onPressed: () {
                    ref.read(notificationControllerProvider).markAllAsRead();
                  },
                ),
            ],
          ),
          body: notifications.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 48,
                        color: colorScheme.outline,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No notifications',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'You\'re all caught up!',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.outline,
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
                    color: colorScheme.outlineVariant,
                  ),
                  itemBuilder: (context, index) {
                    final notification = notifications[index];
                    return _NotificationItem(notification: notification);
                  },
                ),
        ),
      ),
    );
  }
}

/// Individual notification item.
class _NotificationItem extends ConsumerWidget {
  const _NotificationItem({required this.notification});

  final AdminNotificationModel notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final controller = ref.read(notificationControllerProvider);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      tileColor: notification.isRead
          ? null
          : colorScheme.primaryContainer.withValues(alpha: 0.3),
      leading: SizedBox(
        width: 48,
        child: Center(
          child: _buildIcon(notification.type, colorScheme),
        ),
      ),
      title: Text(
        notification.title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: notification.isRead ? FontWeight.w500 : FontWeight.w600,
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
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          Text(
            _formatTime(notification.createdAt),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colorScheme.outline,
            ),
          ),
        ],
      ),
      trailing: _buildTrailing(
        context,
        notification,
        colorScheme,
        controller,
      ),
      onTap: () {
        if (!notification.isRead) {
          controller.markAsRead(notification.id);
        }
      },
    );
  }

  Widget _buildIcon(AdminNotificationType type, ColorScheme colorScheme) {
    final iconData = switch (type) {
      AdminNotificationType.conflictAlert => Icons.warning_rounded,
      AdminNotificationType.healthWarning => Icons.health_and_safety_rounded,
      AdminNotificationType.eventPending => Icons.event_rounded,
      AdminNotificationType.clubPending => Icons.groups_rounded,
      AdminNotificationType.contentModeration => Icons.flag_rounded,
      AdminNotificationType.info => Icons.info_rounded,
    };

    final color = switch (type) {
      AdminNotificationType.conflictAlert => colorScheme.error,
      AdminNotificationType.healthWarning => AppColors.warning,
      AdminNotificationType.eventPending => colorScheme.primary,
      AdminNotificationType.clubPending => colorScheme.primary,
      AdminNotificationType.contentModeration => colorScheme.error,
      AdminNotificationType.info => colorScheme.outline,
    };

    return Icon(iconData, color: color, size: 24);
  }

  Widget _buildTrailing(
    BuildContext context,
    AdminNotificationModel notification,
    ColorScheme colorScheme,
    NotificationController controller,
  ) {
    return PopupMenuButton(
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
              Icon(Icons.delete_outline, size: 18, color: colorScheme.error),
              const SizedBox(width: 8),
              Text(
                'Delete',
                style: TextStyle(color: colorScheme.error),
              ),
            ],
          ),
          onTap: () {
            controller.deleteNotification(notification.id);
          },
        ),
      ],
    );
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
