/// Preview: Presence Marking — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewPresenceMarking extends StatelessWidget {
  const PreviewPresenceMarking({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Presence Marking')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.info.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: AppColors.info),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Mark attendance for students who cannot use QR check-in.',
                    style: TextStyle(fontSize: 12, color: AppColors.info),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _PresenceTile(
            name: 'Ahmad Razif',
            studentId: '2301234',
            present: true,
          ),
          const _PresenceTile(
            name: 'Sarah Lim',
            studentId: '2301567',
            present: true,
          ),
          const _PresenceTile(
            name: 'Raj Kumar',
            studentId: '2301890',
            present: false,
          ),
          const _PresenceTile(
            name: 'Wei Ling',
            studentId: '2302001',
            present: false,
          ),
        ],
      ),
    );
  }
}

class _PresenceTile extends StatelessWidget {
  const _PresenceTile({
    required this.name,
    required this.studentId,
    required this.present,
  });
  final String name, studentId;
  final bool present;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: present
            ? AppColors.success.withValues(alpha: 0.15)
            : AppColors.grey.withValues(alpha: 0.3),
        child: Icon(
          present ? Icons.check : Icons.close,
          color: present ? AppColors.success : AppColors.greyDark,
          size: 20,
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
      trailing: Switch(
        value: present,
        onChanged: (_) {},
        activeThumbColor: AppColors.success,
      ),
    );
  }
}
