/// Dashboard Overview Screen.
library;

import 'package:flutter/material.dart';

/// Overview dashboard with statistics and quick actions.
class DashboardOverviewScreen extends StatelessWidget {
  const DashboardOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stats Cards Row
          Row(
            children: [
              _buildStatCard(
                context,
                'Total Clubs',
                '24',
                Icons.groups,
                colorScheme.primaryContainer,
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                context,
                'Pending Events',
                '8',
                Icons.event,
                colorScheme.secondaryContainer,
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                context,
                'Active Users',
                '1,247',
                Icons.people,
                colorScheme.tertiaryContainer,
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                context,
                'Reports',
                '3',
                Icons.warning,
                colorScheme.errorContainer,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Placeholder sections
          Text(
            'Recent Activity',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(child: Text('Activity feed coming soon...')),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(title, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
