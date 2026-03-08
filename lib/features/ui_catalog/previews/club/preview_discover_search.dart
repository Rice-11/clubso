/// Preview: Discover Search — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewDiscoverSearch extends StatelessWidget {
  const PreviewDiscoverSearch({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: false,
          decoration: InputDecoration(
            hintText: 'Search clubs and events…',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            filled: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            prefixIcon: const Icon(Icons.search, size: 20),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Results for "tech"',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 12),
          _SearchResult(
            title: 'Tech Society',
            subtitle: 'Club · 124 members',
            icon: Icons.groups,
          ),
          _SearchResult(
            title: 'Tech Talk Series',
            subtitle: 'Event · Mon, 15 Mar',
            icon: Icons.event,
          ),
          _SearchResult(
            title: 'Annual Hackathon',
            subtitle: 'Event · Wed, 20 Mar',
            icon: Icons.event,
          ),
          const SizedBox(height: 24),
          Text(
            'Recent Searches',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 8),
          _RecentChip(label: 'photography'),
          _RecentChip(label: 'debate'),
          _RecentChip(label: 'music'),
        ],
      ),
    );
  }
}

class _SearchResult extends StatelessWidget {
  const _SearchResult({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: AppColors.brandLight,
        child: Icon(icon, color: AppColors.brandDark, size: 20),
      ),
      title: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: AppColors.greyDark,
        size: 18,
      ),
      onTap: () {},
    );
  }
}

class _RecentChip extends StatelessWidget {
  const _RecentChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          const Icon(Icons.history, size: 16, color: AppColors.greyDark),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: AppColors.greyDark)),
        ],
      ),
    );
  }
}
