import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

class PreviewNotificationPrefs extends StatefulWidget {
  const PreviewNotificationPrefs({super.key});

  @override
  State<PreviewNotificationPrefs> createState() =>
      _PreviewNotificationPrefsState();
}

class _PreviewNotificationPrefsState extends State<PreviewNotificationPrefs> {
  bool _eventReminders = true;
  bool _applicationUpdates = true;
  bool _waitlistPromotions = true;
  bool _clubAnnouncements = true;
  bool _badgeEarned = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Preferences')),
      body: ListView(
        children: [
          const SizedBox(height: 8),

          // ── Events ──────────────────────────────────────────────────────
          _Header('Events', theme),
          SwitchListTile(
            value: _eventReminders,
            onChanged: (v) => setState(() => _eventReminders = v),
            title: const Text('Event Reminders'),
            subtitle: const Text('24h and 1h before events you registered for'),
            activeThumbColor: AppColors.brand,
          ),

          const Divider(),

          // ── Clubs ────────────────────────────────────────────────────────
          _Header('Clubs', theme),
          SwitchListTile(
            value: _applicationUpdates,
            onChanged: (v) => setState(() => _applicationUpdates = v),
            title: const Text('Application Updates'),
            subtitle: const Text('When your club applications are reviewed'),
            activeThumbColor: AppColors.brand,
          ),
          SwitchListTile(
            value: _waitlistPromotions,
            onChanged: (v) => setState(() => _waitlistPromotions = v),
            title: const Text('Waitlist Promotions'),
            subtitle: const Text('When you move from waitlist to registered'),
            activeThumbColor: AppColors.brand,
          ),
          SwitchListTile(
            value: _clubAnnouncements,
            onChanged: (v) => setState(() => _clubAnnouncements = v),
            title: const Text('Club Announcements'),
            subtitle: const Text('Posts and updates from your clubs'),
            activeThumbColor: AppColors.brand,
          ),

          const Divider(),

          // ── Achievements ─────────────────────────────────────────────────
          _Header('Achievements', theme),
          SwitchListTile(
            value: _badgeEarned,
            onChanged: (v) => setState(() => _badgeEarned = v),
            title: const Text('Badge Earned'),
            subtitle: const Text('When you earn a new badge'),
            activeThumbColor: AppColors.brand,
          ),

          const Divider(),

          // ── System ───────────────────────────────────────────────────────
          _Header('System', theme),
          // Emergency alerts locked ON — cannot be disabled.
          SwitchListTile(
            value: true,
            onChanged: null,
            title: const Text('Emergency Alerts'),
            subtitle: const Text(
              'Critical university notifications — always on',
            ),
            secondary: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'Required',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.danger,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.label, this.theme);
  final String label;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: AppColors.greyDark,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
