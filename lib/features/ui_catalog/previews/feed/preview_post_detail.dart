/// Preview: Post Detail — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewPostDetail extends StatelessWidget {
  const PreviewPostDetail({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Post Detail')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Post header
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.brandLight,
                child: const Text(
                  'T',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.brand,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tech Society',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '2 hours ago',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '🎉 Excited to announce our Annual Hackathon 2024! Registration opens next Monday. Teams of 3-5 members welcome. Prizes worth RM5,000!',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.favorite_border, size: 20, color: AppColors.greyDark),
              const SizedBox(width: 4),
              const Text('24', style: TextStyle(color: AppColors.greyDark)),
              const SizedBox(width: 16),
              Icon(
                Icons.chat_bubble_outline,
                size: 20,
                color: AppColors.greyDark,
              ),
              const SizedBox(width: 4),
              const Text('8', style: TextStyle(color: AppColors.greyDark)),
            ],
          ),
          const Divider(height: 32),
          Text(
            'Comments',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _MockComment(
            name: 'Ahmad Razif',
            comment: 'Can\'t wait! Is there a theme this year?',
            time: '1h ago',
          ),
          _MockComment(
            name: 'Sarah Lim',
            comment: 'Count me in! Looking for teammates 🙌',
            time: '45m ago',
          ),
          _MockComment(
            name: 'Raj Kumar',
            comment: 'Will there be food provided?',
            time: '30m ago',
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Write a comment…',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              filled: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              suffixIcon: IconButton(
                icon: const Icon(Icons.send, color: AppColors.brand),
                onPressed: () {},
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MockComment extends StatelessWidget {
  const _MockComment({
    required this.name,
    required this.comment,
    required this.time,
  });

  final String name;
  final String comment;
  final String time;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.grey,
            child: Text(
              name[0],
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      time,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(comment, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
