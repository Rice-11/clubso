/// Preview: Club Dashboard (Leader view) — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewClubDashboard extends StatelessWidget {
  const PreviewClubDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Club Dashboard')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Tech Society Dashboard',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatCard(
                label: 'Members',
                value: '124',
                icon: Icons.people,
                color: AppColors.brand,
              ),
              const SizedBox(width: 12),
              _StatCard(
                label: 'Events',
                value: '8',
                icon: Icons.event,
                color: AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _StatCard(
                label: 'Pending Apps',
                value: '3',
                icon: Icons.pending_actions,
                color: AppColors.warning,
              ),
              const SizedBox(width: 12),
              _StatCard(
                label: 'Posts',
                value: '15',
                icon: Icons.article,
                color: AppColors.info,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Quick Actions',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _DashTile(
            icon: Icons.person_add,
            text: 'Review Applications',
            badge: '3',
          ),
          _DashTile(
            icon: Icons.event_available,
            text: 'Create Event',
            badge: null,
          ),
          _DashTile(icon: Icons.edit_note, text: 'Create Post', badge: null),
          _DashTile(icon: Icons.folder, text: 'Documents', badge: null),
          _DashTile(icon: Icons.people, text: 'Manage Members', badge: null),
          _DashTile(
            icon: Icons.swap_horiz,
            text: 'Leadership Transfer',
            badge: null,
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label, value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.greyDark),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashTile extends StatelessWidget {
  const _DashTile({required this.icon, required this.text, this.badge});
  final IconData icon;
  final String text;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.brandDark),
      title: Text(text),
      trailing: badge != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                badge!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.warning,
                ),
              ),
            )
          : const Icon(Icons.chevron_right, color: AppColors.greyDark),
      onTap: () {},
    );
  }
}
