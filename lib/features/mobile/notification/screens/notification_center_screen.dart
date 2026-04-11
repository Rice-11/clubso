library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../models/notification_model.dart';
import '../providers/notification_providers.dart';

class NotificationCenterScreen extends ConsumerStatefulWidget {
  const NotificationCenterScreen({required this.profileId, super.key});

  final String profileId;

  @override
  ConsumerState<NotificationCenterScreen> createState() =>
      _NotificationCenterScreenState();
}

class _NotificationCenterScreenState
    extends ConsumerState<NotificationCenterScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(notificationsProvider.notifier).load(widget.profileId),
    );
  }

  void _navigateTo(BuildContext context, NotificationModel notif) {
    switch (notif.type) {
      case NotificationType.eventReminder:
      case NotificationType.eventCancelled:
      case NotificationType.eventDelayed:
      case NotificationType.waitlistPromotion:
        if (notif.referenceId != null) {
          context.pushNamed(
            RouteNames.eventDetail,
            pathParameters: {'id': notif.referenceId!},
          );
        }
        break;
      case NotificationType.applicationApproved:
        if (notif.referenceType == 'event' && notif.referenceId != null) {
          context.pushNamed(
            RouteNames.eventDetail,
            pathParameters: {'id': notif.referenceId!},
          );
        } else if (notif.referenceId != null) {
          context.pushNamed(
            RouteNames.clubDetail,
            pathParameters: {'id': notif.referenceId!},
          );
        }
        break;
      case NotificationType.applicationRejected:
        if (notif.referenceType == 'event' && notif.referenceId != null) {
          context.pushNamed(
            RouteNames.eventDetail,
            pathParameters: {'id': notif.referenceId!},
          );
        } else {
          context.pushNamed(RouteNames.myApplications);
        }
        break;
      case NotificationType.badgeEarned:
        context.pushNamed(RouteNames.myBadges);
        break;
      case NotificationType.announcementPosted:
        context.goNamed(RouteNames.feed);
        break;
      case NotificationType.checkInConfirmed:
        if (notif.referenceId != null) {
          context.pushNamed(
            RouteNames.eventDetail,
            pathParameters: {'id': notif.referenceId!},
          );
        }
        break;
      case NotificationType.memberSuspended:
      case NotificationType.memberBanned:
      case NotificationType.leadershipTransferRequested:
        if (notif.referenceId != null) {
          context.pushNamed(
            RouteNames.clubDetail,
            pathParameters: {'id': notif.referenceId!},
          );
        }
        break;
      case NotificationType.emergencyAlert:
        context.pushNamed(RouteNames.maintenance);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (state.unreadCount > 0)
            TextButton(
              onPressed: () => ref
                  .read(notificationsProvider.notifier)
                  .markAllAsRead(widget.profileId),
              child: const Text(
                'Mark all read',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brand,
                ),
              ),
            ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_none,
                    size: 64,
                    color: AppColors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No notifications',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            )
          : ListView.separated(
              itemCount: state.notifications.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: AppColors.grey),
              itemBuilder: (context, index) {
                final notif = state.notifications[index];
                return _NotificationTile(
                  notification: notif,
                  onTap: () {
                    ref
                        .read(notificationsProvider.notifier)
                        .markAsRead(notif.id);
                    _navigateTo(context, notif);
                  },
                );
              },
            ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final NotificationModel notification;
  final VoidCallback onTap;

  IconData get _icon => switch (notification.type) {
    NotificationType.eventReminder => Icons.event,
    NotificationType.eventCancelled => Icons.event_busy,
    NotificationType.eventDelayed => Icons.schedule,
    NotificationType.applicationApproved => Icons.check_circle,
    NotificationType.applicationRejected => Icons.cancel,
    NotificationType.waitlistPromotion => Icons.arrow_upward,
    NotificationType.badgeEarned => Icons.emoji_events,
    NotificationType.announcementPosted => Icons.campaign,
    NotificationType.checkInConfirmed => Icons.qr_code_scanner,
    NotificationType.memberSuspended => Icons.pause_circle_outline,
    NotificationType.memberBanned => Icons.block,
    NotificationType.emergencyAlert => Icons.warning,
    NotificationType.leadershipTransferRequested => Icons.swap_horiz,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeStr = DateFormat(
      'd MMM · h:mm a',
    ).format(notification.createdAt.toLocal());

    return InkWell(
      onTap: onTap,
      child: Container(
        color: notification.isRead
            ? null
            : AppColors.brandLight.withValues(alpha: 0.3),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.brandLight,
              child: Icon(_icon, size: 20, color: AppColors.brandDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: notification.isRead
                          ? FontWeight.normal
                          : FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notification.body,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timeStr,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
            if (!notification.isRead)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 4),
                decoration: const BoxDecoration(
                  color: AppColors.brand,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
