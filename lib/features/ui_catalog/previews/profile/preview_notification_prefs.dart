/// Preview: Notification Preferences — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewNotificationPrefs extends StatelessWidget {
  const PreviewNotificationPrefs({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Notification Prefs')),
      body: ListView(
        children: const [
          _PrefTile(
            title: 'Event Reminders',
            subtitle: 'Get notified before events start',
            value: true,
          ),
          _PrefTile(
            title: 'Club Announcements',
            subtitle: 'Posts from your clubs',
            value: true,
          ),
          _PrefTile(
            title: 'Application Updates',
            subtitle: 'Status changes on your applications',
            value: true,
          ),
          _PrefTile(
            title: 'Badge Earned',
            subtitle: 'When you earn a new badge',
            value: false,
          ),
          _PrefTile(
            title: 'Event Cancellations',
            subtitle: 'When events are cancelled or delayed',
            value: true,
          ),
          _PrefTile(
            title: 'Emergency Alerts',
            subtitle: 'Critical university announcements',
            value: true,
          ),
        ],
      ),
    );
  }
}

class _PrefTile extends StatelessWidget {
  const _PrefTile({
    required this.title,
    required this.subtitle,
    required this.value,
  });
  final String title, subtitle;
  final bool value;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
      ),
      value: value,
      onChanged: (_) {},
      activeThumbColor: AppColors.brand,
    );
  }
}
