library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../providers/social_providers.dart';

class CommentModerationScreen extends ConsumerWidget {
  const CommentModerationScreen({required this.clubId, super.key});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final commentsAsync = ref.watch(clubCommentsProvider(clubId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Comment Moderation')),
      body: commentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (comments) {
          if (comments.isEmpty) {
            return Center(
              child: Text(
                'No comments to moderate',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: comments.length,
            separatorBuilder: (_, _) => Divider(color: AppColors.grey),
            itemBuilder: (context, index) {
              final comment = comments[index];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  comment.content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${comment.authorName ?? 'Unknown'} · '
                  '${DateFormat('d MMM').format(comment.createdAt.toLocal())}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
                trailing: comment.isHidden
                    ? Chip(
                        label: const Text('Hidden'),
                        backgroundColor: AppColors.danger.withValues(
                          alpha: 0.1,
                        ),
                        labelStyle: const TextStyle(color: AppColors.danger),
                      )
                    : TextButton(
                        onPressed: () => ref
                            .read(commentsProvider.notifier)
                            .hideComment(comment.id),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        child: const Text('Hide'),
                      ),
              );
            },
          );
        },
      ),
    );
  }
}
