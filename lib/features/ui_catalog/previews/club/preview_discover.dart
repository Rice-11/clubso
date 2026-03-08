/// Preview: Discover (Tab) — static replica with mock clubs/events.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewDiscover extends StatelessWidget {
  const PreviewDiscover({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Preview: Discover'),
        actions: [IconButton(icon: const Icon(Icons.search), onPressed: () {})],
      ),
      body: ListView(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: GestureDetector(
              onTap: () {},
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search, color: AppColors.greyDark, size: 20),
                    SizedBox(width: 10),
                    Text(
                      'Search clubs and events…',
                      style: TextStyle(color: AppColors.greyDark, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Clubs section ────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  'Popular Clubs',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                TextButton(onPressed: () {}, child: const Text('See All')),
              ],
            ),
          ),
          SizedBox(
            height: 160,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: const [
                _MockClubCard(name: 'Tech Society', members: 124, initial: 'T'),
                _MockClubCard(
                  name: 'Photography Club',
                  members: 89,
                  initial: 'P',
                ),
                _MockClubCard(
                  name: 'Debate Society',
                  members: 67,
                  initial: 'D',
                ),
                _MockClubCard(name: 'Music Club', members: 52, initial: 'M'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Events section ────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  'Upcoming Events',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                TextButton(onPressed: () {}, child: const Text('See All')),
              ],
            ),
          ),
          const _MockEventCard(
            title: 'Annual Hackathon 2024',
            club: 'Tech Society',
            date: 'Mon, 15 Mar · 9:00 AM',
            spots: '42/100',
          ),
          const _MockEventCard(
            title: 'Photography Workshop',
            club: 'Photography Club',
            date: 'Wed, 17 Mar · 2:00 PM',
            spots: '18/30',
          ),
          const _MockEventCard(
            title: 'Inter-Faculty Debate',
            club: 'Debate Society',
            date: 'Fri, 19 Mar · 10:00 AM',
            spots: '24/50',
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _MockClubCard extends StatelessWidget {
  const _MockClubCard({
    required this.name,
    required this.members,
    required this.initial,
  });

  final String name;
  final int members;
  final String initial;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 130,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.brandLight,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.brand,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                name,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '$members members',
                style: const TextStyle(fontSize: 10, color: AppColors.greyDark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MockEventCard extends StatelessWidget {
  const _MockEventCard({
    required this.title,
    required this.club,
    required this.date,
    required this.spots,
  });

  final String title;
  final String club;
  final String date;
  final String spots;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.brandLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.event, color: AppColors.brandDark),
        ),
        title: Text(
          title,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              club,
              style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 12,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 4),
                Text(
                  date,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.brandLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            spots,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.brandDark,
            ),
          ),
        ),
      ),
    );
  }
}
