/// Preview: Public Profile — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewPublicProfile extends StatelessWidget {
  const PreviewPublicProfile({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Public Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: AppColors.brand,
              child: const Text(
                'SL',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              'Sarah Lim',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Faculty of Computing & IT',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              '📸 Photography enthusiast | Tech lover',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _Stat(value: '2', label: 'Clubs'),
              _Stat(value: '8', label: 'Events'),
              _Stat(value: '3', label: 'Badges'),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Clubs',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const _ClubChip(name: 'Photography Club'),
          const _ClubChip(name: 'Tech Society'),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value, label;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.brand,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
        ),
      ],
    );
  }
}

class _ClubChip extends StatelessWidget {
  const _ClubChip({required this.name});
  final String name;
  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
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
      title: Text(name),
      trailing: const Icon(
        Icons.chevron_right,
        color: AppColors.greyDark,
        size: 18,
      ),
      onTap: () {},
    );
  }
}
