library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../providers/notification_prefs_provider.dart';

class NotificationPreferencesScreen extends ConsumerWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(notificationPrefsProvider);
    final notifier = ref.read(notificationPrefsProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Preferences')),
      body: ListView(
        children: [
          const SizedBox(height: 8),

          // ── Events ──────────────────────────────────────────────────────
          _Header('Events', theme),
          SwitchListTile(
            value: prefs.eventReminders,
            onChanged: (v) => notifier.toggle(eventReminders: v),
            title: const Text('Event Reminders'),
            subtitle: const Text('24h and 1h before events you registered for'),
            activeThumbColor: AppColors.brand,
          ),

          const Divider(),

          // ── Clubs ────────────────────────────────────────────────────────
          _Header('Clubs', theme),
          SwitchListTile(
            value: prefs.applicationUpdates,
            onChanged: (v) => notifier.toggle(applicationUpdates: v),
            title: const Text('Application Updates'),
            subtitle: const Text('When your club applications are reviewed'),
            activeThumbColor: AppColors.brand,
          ),
          SwitchListTile(
            value: prefs.waitlistPromotions,
            onChanged: (v) => notifier.toggle(waitlistPromotions: v),
            title: const Text('Waitlist Promotions'),
            subtitle: const Text('When you move from waitlist to registered'),
            activeThumbColor: AppColors.brand,
          ),
          SwitchListTile(
            value: prefs.clubAnnouncements,
            onChanged: (v) => notifier.toggle(clubAnnouncements: v),
            title: const Text('Club Announcements'),
            subtitle: const Text('Posts and updates from your clubs'),
            activeThumbColor: AppColors.brand,
          ),

          const Divider(),

          // ── Achievements ─────────────────────────────────────────────────
          _Header('Achievements', theme),
          SwitchListTile(
            value: prefs.badgeEarned,
            onChanged: (v) => notifier.toggle(badgeEarned: v),
            title: const Text('Badge Earned'),
            subtitle: const Text('When you earn a new badge'),
            activeThumbColor: AppColors.brand,
          ),

          const Divider(),

          // ── System ───────────────────────────────────────────────────────
          _Header('System', theme),
          // C19: Emergency alerts are locked ON — cannot be disabled.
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
