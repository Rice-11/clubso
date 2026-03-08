/// Preview: Leader Applications — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewLeaderApplications extends StatelessWidget {
  const PreviewLeaderApplications({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Applications')),
      body: ListView(
        children: const [
          _AppTile(
            name: 'John Tan',
            studentId: '2301567',
            status: 'Pending',
            statusColor: AppColors.warning,
          ),
          _AppTile(
            name: 'Priya Das',
            studentId: '2301890',
            status: 'Pending',
            statusColor: AppColors.warning,
          ),
          _AppTile(
            name: 'Mei Ling',
            studentId: '2301234',
            status: 'Pending',
            statusColor: AppColors.warning,
          ),
          _AppTile(
            name: 'Ali Hassan',
            studentId: '2300456',
            status: 'Approved',
            statusColor: AppColors.success,
          ),
          _AppTile(
            name: 'David Wong',
            studentId: '2300789',
            status: 'Rejected',
            statusColor: AppColors.danger,
          ),
        ],
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  const _AppTile({
    required this.name,
    required this.studentId,
    required this.status,
    required this.statusColor,
  });
  final String name, studentId, status;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.brandLight,
        child: Text(
          name[0],
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.brand,
          ),
        ),
      ),
      title: Text(
        name,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        studentId,
        style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          status,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: statusColor,
          ),
        ),
      ),
      onTap: () {},
    );
  }
}
