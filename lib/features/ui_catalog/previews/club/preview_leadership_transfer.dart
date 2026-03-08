/// Preview: Leadership Transfer — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewLeadershipTransfer extends StatelessWidget {
  const PreviewLeadershipTransfer({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Leadership Transfer')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(Icons.swap_horiz, size: 56, color: AppColors.brand),
          const SizedBox(height: 16),
          Text(
            'Transfer Leadership',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Select a member to transfer the President role to. This action cannot be undone.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.greyDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Text(
            'Eligible Members',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _TransferTile(name: 'Sarah Lim', role: 'Vice President'),
          _TransferTile(name: 'Raj Kumar', role: 'Secretary'),
          _TransferTile(name: 'Wei Ling', role: 'Treasurer'),
        ],
      ),
    );
  }
}

class _TransferTile extends StatelessWidget {
  const _TransferTile({required this.name, required this.role});
  final String name, role;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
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
        subtitle: Text(
          role,
          style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
        ),
        trailing: OutlinedButton(
          onPressed: () {},
          child: const Text('Transfer'),
        ),
      ),
    );
  }
}
