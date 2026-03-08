/// Preview: Club Events — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewClubEvents extends StatelessWidget {
  const PreviewClubEvents({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Club Events')),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: AppColors.brand,
        child: const Icon(Icons.add, color: AppColors.black),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _EventCard(
            title: 'Annual Hackathon 2024',
            date: 'Mon, 15 Mar · 9:00 AM',
            status: 'Published',
            statusColor: AppColors.success,
            registered: 42,
            capacity: 100,
          ),
          _EventCard(
            title: 'Tech Talk: Flutter',
            date: 'Wed, 20 Mar · 2:00 PM',
            status: 'Draft',
            statusColor: AppColors.greyDark,
            registered: 0,
            capacity: 50,
          ),
          _EventCard(
            title: 'Workshop: AI Basics',
            date: 'Fri, 22 Mar · 10:00 AM',
            status: 'Approved',
            statusColor: AppColors.info,
            registered: 15,
            capacity: 30,
          ),
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.title,
    required this.date,
    required this.status,
    required this.statusColor,
    required this.registered,
    required this.capacity,
  });
  final String title, date, status;
  final Color statusColor;
  final int registered, capacity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 14,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 4),
                Text(
                  date,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.people, size: 14, color: AppColors.greyDark),
                const SizedBox(width: 4),
                Text(
                  '$registered / $capacity registered',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
