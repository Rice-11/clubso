library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/post_model.dart';
import '../models/report_model.dart';
import '../providers/social_providers.dart';
import '../widgets/poll_vote_section.dart';
import '../widgets/report_sheet.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({required this.postId, super.key});

  final String postId;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(commentsProvider.notifier).load(widget.postId),
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final postAsync = ref.watch(postDetailProvider(widget.postId));
    final commentsState = ref.watch(commentsProvider);
    final profileId = ref.watch(profileProvider).profile?.profileId ?? '';
    final theme = Theme.of(context);

    ref.listen(commentsProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Post'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => ReportSheet.show(
              context,
              reporterId: profileId,
              contentType: ContentType.post,
              targetId: widget.postId,
            ),
          ),
        ],
      ),
      body: postAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load post: $e')),
        data: (post) => Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Post content
                  _PostBody(post: post),
                  const SizedBox(height: 24),
                  // Comments
                  Text(
                    'Comments (${post.commentCount})',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 12),
                  if (commentsState.isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (commentsState.comments.isEmpty)
                    Text(
                      'No comments yet.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    )
                  else
                    ...commentsState.comments.map(
                      (c) => ListTile(
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.brandLight,
                          child: Text(
                            (c.authorName?.isNotEmpty == true)
                                ? c.authorName![0].toUpperCase()
                                : '?',
                          ),
                        ),
                        title: Text(
                          c.authorName ?? 'Anonymous',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(c.content),
                        trailing: c.canDelete(profileId)
                            ? IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.danger,
                                ),
                                tooltip: 'Delete comment',
                                onPressed: () => ref
                                    .read(commentsProvider.notifier)
                                    .deleteComment(c.id),
                              )
                            : Text(
                                DateFormat(
                                  'd MMM',
                                ).format(c.createdAt.toLocal()),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.greyDark,
                                ),
                              ),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                ],
              ),
            ),
            // Comment input
            Container(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                top: 8,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                border: Border(top: BorderSide(color: AppColors.grey)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: InputDecoration(
                        hintText: 'Add a comment…',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                      textInputAction: TextInputAction.send,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: commentsState.isSubmitting
                        ? null
                        : () async {
                            final text = _commentController.text.trim();
                            if (text.isEmpty) return;
                            final ok = await ref
                                .read(commentsProvider.notifier)
                                .addComment(
                                  postId: widget.postId,
                                  authorId: profileId,
                                  content: text,
                                );
                            if (ok) _commentController.clear();
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      foregroundColor: AppColors.black,
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(12),
                    ),
                    child: const Icon(Icons.send, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PostBody extends StatelessWidget {
  const _PostBody({required this.post});

  final PostModel post;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.brandLight,
              child: Text(
                (post.clubName?.isNotEmpty == true)
                    ? post.clubName![0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.brandDark,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  post.clubName ?? 'Club',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  DateFormat(
                    'd MMM yyyy · h:mm a',
                  ).format(post.createdAt.toLocal()),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(post.caption, style: theme.textTheme.bodyLarge),
        if (post.imageUrl != null) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: post.imageUrl!,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        ],
        // Poll options
        if (post.postType == PostType.poll &&
            post.pollOptions.isNotEmpty) ...[
          const SizedBox(height: 16),
          PollVoteSection(post: post),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(Icons.favorite_border, size: 18, color: AppColors.greyDark),
            const SizedBox(width: 4),
            Text(
              '${post.likeCount}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(width: 16),
            Icon(
              Icons.chat_bubble_outline,
              size: 18,
              color: AppColors.greyDark,
            ),
            const SizedBox(width: 4),
            Text(
              '${post.commentCount}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
