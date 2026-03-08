/// Preview: My Applications — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewMyApplications extends StatelessWidget {
  const PreviewMyApplications({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: My Applications')),
      body: ListView(
        children: const [
          _AppTile(
            club: 'Music Club',
            status: 'Pending Review',
            color: AppColors.warning,
            date: '5 Mar 2024',
          ),
          _AppTile(
            club: 'Tech Society',
            status: 'Approved',
            color: AppColors.success,
            date: '1 Feb 2024',
          ),
          _AppTile(
            club: 'Sports Club',
            status: 'Rejected',
            color: AppColors.danger,
            date: '15 Jan 2024',
          ),
        ],
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  const _AppTile({
    required this.club,
    required this.status,
    required this.color,
    required this.date,
  });
  final String club, status, date;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.brandLight,
        child: Text(
          club[0],
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.brand,
          ),
        ),
      ),
      title: Text(
        club,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        'Applied $date',
        style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          status,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }
}
