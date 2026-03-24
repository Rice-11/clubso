import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────

class _MockBadge {
  const _MockBadge(this.name);
  final String name;
}

class _MockEvent {
  const _MockEvent({
    required this.title,
    required this.date,
    required this.isVolunteer,
  });
  final String title;
  final String date;
  final bool isVolunteer;
}

const _kBadges = [
  _MockBadge('First Steps'),
  _MockBadge('Event Pro'),
  _MockBadge('Club Member'),
  _MockBadge('Volunteer'),
  _MockBadge('Team Player'),
];

const _kEvents = [
  _MockEvent(
    title: 'Annual Hackathon 2025',
    date: '15 Mar 2025',
    isVolunteer: false,
  ),
  _MockEvent(
    title: 'UI/UX Workshop',
    date: '10 Mar 2025',
    isVolunteer: false,
  ),
  _MockEvent(
    title: 'Welcome Week Volunteer',
    date: '1 Mar 2025',
    isVolunteer: true,
  ),
  _MockEvent(
    title: 'Photography Walk',
    date: '20 Feb 2025',
    isVolunteer: false,
  ),
  _MockEvent(
    title: 'Drama Club Showcase',
    date: '10 Feb 2025',
    isVolunteer: false,
  ),
];

// ─────────────────────────────────────────────────────────────────────────────

class PreviewParticipationSummary extends StatelessWidget {
  const PreviewParticipationSummary({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Portfolio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Stats row
          Row(
            children: [
              _StatCard(
                label: 'Events',
                value: '${_kEvents.length}',
                icon: Icons.event,
                color: AppColors.brand,
              ),
              const SizedBox(width: 12),
              _StatCard(
                label: 'Vol. Hours',
                value: '2h',
                icon: Icons.volunteer_activism,
                color: AppColors.info,
              ),
              const SizedBox(width: 12),
              _StatCard(
                label: 'Clubs',
                value: '2',
                icon: Icons.group,
                color: AppColors.brandDark,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Badges section
          _SectionHeader(
            title: 'Badges Earned',
            count: _kBadges.length,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _kBadges.map((b) {
              return Chip(
                avatar: const Icon(
                  Icons.star,
                  size: 16,
                  color: AppColors.award,
                ),
                label: Text(
                  b.name,
                  style: const TextStyle(fontSize: 12),
                ),
                backgroundColor: AppColors.award.withValues(alpha: 0.1),
                side: BorderSide.none,
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // Event history
          _SectionHeader(
            title: 'Event History',
            count: _kEvents.length,
          ),
          const SizedBox(height: 8),
          ..._kEvents.map((event) => _EventHistoryTile(event: event)),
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

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.greyDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.brand.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.brandDark,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

class _EventHistoryTile extends StatelessWidget {
  const _EventHistoryTile({required this.event});

  final _MockEvent event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              (event.isVolunteer ? AppColors.info : AppColors.brand)
                  .withValues(alpha: 0.15),
          child: Icon(
            event.isVolunteer ? Icons.volunteer_activism : Icons.event,
            color: event.isVolunteer ? AppColors.info : AppColors.brand,
            size: 18,
          ),
        ),
        title: Text(
          event.title,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          event.date,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.greyDark,
          ),
        ),
        trailing: event.isVolunteer
            ? const Chip(
                label: Text(
                  '+2h',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.info,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                backgroundColor: Color(0xFFE3F0FF),
                side: BorderSide.none,
                padding: EdgeInsets.zero,
              )
            : null,
      ),
    );
  }
}
