/// Preview: Participation Summary — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewParticipationSummary extends StatelessWidget {
  const PreviewParticipationSummary({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Participation')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Summary cards
          Row(
            children: [
              _SumCard(
                label: 'Events Attended',
                value: '12',
                icon: Icons.event_available,
                color: AppColors.brand,
              ),
              const SizedBox(width: 12),
              _SumCard(
                label: 'Volunteer Hours',
                value: '24',
                icon: Icons.volunteer_activism,
                color: AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _SumCard(
                label: 'Clubs Joined',
                value: '3',
                icon: Icons.groups,
                color: AppColors.info,
              ),
              const SizedBox(width: 12),
              _SumCard(
                label: 'Badges Earned',
                value: '5',
                icon: Icons.emoji_events,
                color: AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Recent Activity',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _ActivityItem(
            text: 'Attended Annual Hackathon 2024',
            date: '15 Mar 2024',
            icon: Icons.event,
          ),
          _ActivityItem(
            text: 'Earned "First Event" badge',
            date: '15 Mar 2024',
            icon: Icons.emoji_events,
          ),
          _ActivityItem(
            text: 'Joined Photography Club',
            date: '10 Mar 2024',
            icon: Icons.group_add,
          ),
          _ActivityItem(
            text: 'Volunteered at Welcome Week',
            date: '1 Mar 2024',
            icon: Icons.volunteer_activism,
          ),
        ],
      ),
    );
  }
}

class _SumCard extends StatelessWidget {
  const _SumCard({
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
              style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityItem extends StatelessWidget {
  const _ActivityItem({
    required this.text,
    required this.date,
    required this.icon,
  });
  final String text, date;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: AppColors.brandLight,
        child: Icon(icon, size: 18, color: AppColors.brandDark),
      ),
      title: Text(text, style: Theme.of(context).textTheme.bodyMedium),
      subtitle: Text(
        date,
        style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
      ),
    );
  }
}
