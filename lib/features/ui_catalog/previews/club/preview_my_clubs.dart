/// Preview: My Clubs — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewMyClubs extends StatelessWidget {
  const PreviewMyClubs({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: My Clubs')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _ClubCard(
            name: 'Tech Society',
            role: 'President',
            status: 'Active',
            memberCount: 124,
          ),
          _ClubCard(
            name: 'Photography Club',
            role: 'Member',
            status: 'Active',
            memberCount: 89,
          ),
          _ClubCard(
            name: 'Debate Society',
            role: 'Committee',
            status: 'Active',
            memberCount: 67,
          ),
        ],
      ),
    );
  }
}

class _ClubCard extends StatelessWidget {
  const _ClubCard({
    required this.name,
    required this.role,
    required this.status,
    required this.memberCount,
  });
  final String name, role, status;
  final int memberCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.brandLight,
          child: Text(
            name[0],
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.brand,
              fontSize: 18,
            ),
          ),
        ),
        title: Text(
          name,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.brand.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                role,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.brand,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$memberCount members',
              style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.greyDark),
        onTap: () {},
      ),
    );
  }
}
