/// Preview: Comment Moderation — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewCommentModeration extends StatelessWidget {
  const PreviewCommentModeration({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Comment Moderation')),
      body: ListView(
        children: const [
          _FlaggedComment(
            user: 'Anonymous User',
            comment: 'This club is terrible!!',
            reason: 'Toxicity detected',
            severity: 'High',
          ),
          _FlaggedComment(
            user: 'John Tan',
            comment: 'Spam link removed',
            reason: 'Spam',
            severity: 'Medium',
          ),
          _FlaggedComment(
            user: 'Guest 123',
            comment: 'Inappropriate content',
            reason: 'Reported by members',
            severity: 'Low',
          ),
        ],
      ),
    );
  }
}

class _FlaggedComment extends StatelessWidget {
  const _FlaggedComment({
    required this.user,
    required this.comment,
    required this.reason,
    required this.severity,
  });
  final String user, comment, reason, severity;

  Color get _color => switch (severity) {
    'High' => AppColors.danger,
    'Medium' => AppColors.warning,
    _ => AppColors.info,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    user,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    severity,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: _color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(comment, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              reason,
              style: TextStyle(fontSize: 11, color: AppColors.greyDark),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.check, size: 14),
                  label: const Text('Approve', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: Icon(
                    Icons.delete_outline,
                    size: 14,
                    color: AppColors.danger,
                  ),
                  label: Text(
                    'Remove',
                    style: TextStyle(fontSize: 12, color: AppColors.danger),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.danger),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
