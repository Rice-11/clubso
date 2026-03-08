/// Preview: Profile (Tab) — static replica with mock user data.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewProfile extends StatelessWidget {
  const PreviewProfile({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Preview: Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.brandLight.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.brand,
                  child: Text(
                    'AR',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Ahmad Razif',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'ahmad.razif@student.tarumt.edu.my',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Student ID: 2301234',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _StatCol(value: '3', label: 'Clubs'),
                    _StatCol(value: '12', label: 'Events'),
                    _StatCol(value: '5', label: 'Badges'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Achievement summary
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.grey),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Text('🏆', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Active Participant',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Attended 12 events this semester',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Action tiles
          Text(
            'Quick Actions',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.badge_outlined,
            title: 'My Badges',
            subtitle: '5 badges earned',
          ),
          _ActionTile(
            icon: Icons.qr_code,
            title: 'Digital ID',
            subtitle: 'Show your student QR',
          ),
          _ActionTile(
            icon: Icons.group_work_outlined,
            title: 'My Clubs',
            subtitle: '3 active memberships',
          ),
          _ActionTile(
            icon: Icons.calendar_today_outlined,
            title: 'My Events',
            subtitle: '2 upcoming events',
          ),
          _ActionTile(
            icon: Icons.pending_actions_outlined,
            title: 'My Applications',
            subtitle: '1 pending',
          ),
          _ActionTile(
            icon: Icons.bar_chart_outlined,
            title: 'Participation Summary',
            subtitle: 'View your activity',
          ),
          _ActionTile(
            icon: Icons.edit_outlined,
            title: 'Edit Profile',
            subtitle: 'Update your information',
          ),
        ],
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  const _StatCol({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.brand,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.brandLight,
        child: Icon(icon, size: 18, color: AppColors.brandDark),
      ),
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
      trailing: const Icon(Icons.chevron_right, color: AppColors.greyDark),
      onTap: () {},
    );
  }
}
