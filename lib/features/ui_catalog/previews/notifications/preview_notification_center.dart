/// Preview: Notification Center — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewNotificationCenter extends StatelessWidget {
  const PreviewNotificationCenter({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Preview: Notifications'),
        actions: [
          TextButton(onPressed: () {}, child: const Text('Mark all read')),
        ],
      ),
      body: ListView(
        children: const [
          _NotifTile(
            icon: Icons.event,
            title: 'Event Reminder',
            body: 'Annual Hackathon 2024 starts in 1 hour!',
            time: '7 Mar · 8:00 AM',
            isRead: false,
          ),
          _NotifTile(
            icon: Icons.check_circle,
            title: 'Application Approved',
            body: 'Your application to Tech Society has been approved.',
            time: '6 Mar · 3:45 PM',
            isRead: false,
          ),
          _NotifTile(
            icon: Icons.emoji_events,
            title: 'Badge Earned',
            body: 'You earned the "Event Regular" badge! 🎉',
            time: '5 Mar · 10:00 AM',
            isRead: true,
          ),
          _NotifTile(
            icon: Icons.campaign,
            title: 'New Announcement',
            body: 'Photography Club posted: Weekend shoot at Botanical Garden',
            time: '4 Mar · 2:30 PM',
            isRead: true,
          ),
          _NotifTile(
            icon: Icons.schedule,
            title: 'Event Delayed',
            body: 'Workshop: AI Basics delayed by 30 minutes.',
            time: '3 Mar · 9:30 AM',
            isRead: true,
          ),
        ],
      ),
    );
  }
}

class _NotifTile extends StatelessWidget {
  const _NotifTile({
    required this.icon,
    required this.title,
    required this.body,
    required this.time,
    required this.isRead,
  });
  final IconData icon;
  final String title, body, time;
  final bool isRead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () {},
      child: Container(
        color: isRead ? null : AppColors.brandLight.withValues(alpha: 0.3),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.brandLight,
              child: Icon(icon, size: 20, color: AppColors.brandDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    body,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    time,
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
