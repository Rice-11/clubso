import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// Mock notification data
const _kNotifications = [
  {
    'id': '1',
    'type': 'badgeEarned',
    'title': 'New badge earned!',
    'body': 'You earned the "Event Enthusiast" badge for attending 5 events.',
    'time': '15 Mar · 9:00 AM',
    'isRead': false,
  },
  {
    'id': '2',
    'type': 'applicationApproved',
    'title': 'Application approved',
    'body':
        'Your application to join CS Society has been approved. Welcome aboard!',
    'time': '14 Mar · 3:30 PM',
    'isRead': false,
  },
  {
    'id': '3',
    'type': 'eventReminder',
    'title': 'Event reminder',
    'body':
        'Annual Hackathon 2025 starts in 1 hour. Don\'t forget to check in!',
    'time': '13 Mar · 8:00 AM',
    'isRead': true,
  },
  {
    'id': '4',
    'type': 'checkInConfirmed',
    'title': 'Check-in confirmed',
    'body': 'You have successfully checked in to Tech Talk: AI in Education.',
    'time': '12 Mar · 2:15 PM',
    'isRead': true,
  },
  {
    'id': '5',
    'type': 'eventDelayed',
    'title': 'Event delayed',
    'body':
        'Drama Club Audition has been delayed by 30 minutes due to venue setup.',
    'time': '11 Mar · 10:45 AM',
    'isRead': true,
  },
  {
    'id': '6',
    'type': 'applicationRejected',
    'title': 'Application outcome',
    'body':
        'Your application to Photography Club was not successful this time.',
    'time': '10 Mar · 5:00 PM',
    'isRead': true,
  },
];

class PreviewNotificationCenter extends StatefulWidget {
  const PreviewNotificationCenter({super.key});

  @override
  State<PreviewNotificationCenter> createState() =>
      _PreviewNotificationCenterState();
}

class _PreviewNotificationCenterState
    extends State<PreviewNotificationCenter> {
  late List<Map<String, dynamic>> _notifications;

  @override
  void initState() {
    super.initState();
    _notifications = _kNotifications
        .map((n) => Map<String, dynamic>.from(n))
        .toList();
  }

  int get _unreadCount =>
      _notifications.where((n) => n['isRead'] == false).length;

  void _markAllRead() {
    setState(() {
      for (final n in _notifications) {
        n['isRead'] = true;
      }
    });
  }

  void _markRead(String id) {
    setState(() {
      final idx = _notifications.indexWhere((n) => n['id'] == id);
      if (idx != -1) {
        _notifications[idx] = {..._notifications[idx], 'isRead': true};
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: _notifications.isEmpty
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
              itemCount: _notifications.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: AppColors.grey),
              itemBuilder: (context, index) {
                final notif = _notifications[index];
                return _NotificationTile(
                  notification: notif,
                  onTap: () => _markRead(notif['id'] as String),
                );
              },
            ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onTap,
  });

  final Map<String, dynamic> notification;
  final VoidCallback onTap;

  IconData get _icon => switch (notification['type'] as String) {
        'eventReminder' => Icons.event,
        'eventCancelled' => Icons.event_busy,
        'eventDelayed' => Icons.schedule,
        'applicationApproved' => Icons.check_circle,
        'applicationRejected' => Icons.cancel,
        'waitlistPromotion' => Icons.arrow_upward,
        'badgeEarned' => Icons.emoji_events,
        'announcementPosted' => Icons.campaign,
        'checkInConfirmed' => Icons.qr_code_scanner,
        'memberSuspended' => Icons.pause_circle_outline,
        'memberBanned' => Icons.block,
        'emergencyAlert' => Icons.warning,
        _ => Icons.notifications_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRead = notification['isRead'] as bool;

    return InkWell(
      onTap: onTap,
      child: Container(
        color: isRead
            ? null
            : AppColors.brandLight.withValues(alpha: 0.3),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.brandLight,
              child: Icon(
                _icon,
                size: 20,
                color: AppColors.brandDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification['title'] as String,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight:
                          isRead ? FontWeight.normal : FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notification['body'] as String,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notification['time'] as String,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
            if (!isRead)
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
