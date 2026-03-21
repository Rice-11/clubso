/// Static preview of [TimetableWebViewScreen].
///
/// Timetable sync flow — instructions view with step tiles.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewTimetableSync extends StatelessWidget {
  const PreviewTimetableSync({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sync Timetable'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.sync_rounded, size: 56, color: AppColors.brand),
          const SizedBox(height: 16),
          Text(
            'How it works',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          _StepTile(
            number: '1',
            title: 'Log in to TARUMT Intranet',
            subtitle:
                'An in-app browser will open. Type your credentials normally — '
                'CLUBSO never sees your password.',
          ),
          const SizedBox(height: 12),
          _StepTile(
            number: '2',
            title: 'Navigate to My Timetable',
            subtitle:
                'Go to Programme → My Timetable. A banner will appear once the '
                'app detects the correct page.',
          ),
          const SizedBox(height: 12),
          _StepTile(
            number: '3',
            title: 'Tap "Extract Timetable"',
            subtitle:
                'The app navigates each of the 14 weeks automatically and '
                'collects your class schedule.',
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.grey.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline, size: 18, color: AppColors.greyDark),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your credentials stay inside the browser and are never '
                    'stored or sent to CLUBSO servers. Only class data is '
                    'extracted and saved locally on your device.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            icon: const Icon(Icons.open_in_browser_rounded),
            label: const Text('Open TARUMT Intranet'),
            onPressed: () {},
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.number,
    required this.title,
    required this.subtitle,
  });

  final String number;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: AppColors.brand,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
