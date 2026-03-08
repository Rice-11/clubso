/// Preview: My Events — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewMyEvents extends StatelessWidget {
  const PreviewMyEvents({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: My Events')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Upcoming',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const _EventTile(
            title: 'Annual Hackathon 2024',
            club: 'Tech Society',
            date: 'Mon, 15 Mar · 9:00 AM',
            status: 'Registered',
          ),
          const _EventTile(
            title: 'Photography Workshop',
            club: 'Photography Club',
            date: 'Wed, 17 Mar · 2:00 PM',
            status: 'Registered',
          ),
          const SizedBox(height: 16),
          Text(
            'Past',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const _EventTile(
            title: 'Debate Training',
            club: 'Debate Society',
            date: 'Fri, 10 Mar · 10:00 AM',
            status: 'Attended',
          ),
          const _EventTile(
            title: 'Welcome Week',
            club: 'Student Council',
            date: 'Mon, 1 Mar · 8:00 AM',
            status: 'Attended',
          ),
        ],
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({
    required this.title,
    required this.club,
    required this.date,
    required this.status,
  });
  final String title, club, date, status;

  @override
  Widget build(BuildContext context) {
    final isPast = status == 'Attended';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isPast
                ? AppColors.grey.withValues(alpha: 0.3)
                : AppColors.brandLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.event,
            color: isPast ? AppColors.greyDark : AppColors.brandDark,
          ),
        ),
        title: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              club,
              style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
            ),
            Text(
              date,
              style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: (isPast ? AppColors.greyDark : AppColors.success).withValues(
              alpha: 0.12,
            ),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            status,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isPast ? AppColors.greyDark : AppColors.success,
            ),
          ),
        ),
        onTap: () {},
      ),
    );
  }
}
