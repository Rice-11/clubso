library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/comment_model.dart';
import '../models/post_model.dart';
import '../models/report_model.dart';
import '../providers/social_providers.dart';
import 'report_sheet.dart';

class CommentSheet extends ConsumerStatefulWidget {
  const CommentSheet({required this.post, super.key});

  final PostModel post;

  static Future<void> show(BuildContext context, PostModel post) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CommentSheet(post: post),
    );
  }

  @override
  ConsumerState<CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends ConsumerState<CommentSheet> {
  final _textController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(commentsProvider.notifier).load(widget.post.id),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submit(String profileId) async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    final ok = await ref.read(commentsProvider.notifier).addComment(
      postId: widget.post.id,
      authorId: profileId,
      content: text,
    );
    if (ok && mounted) _textController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final commentsState = ref.watch(commentsProvider);
    final profileId = ref.watch(profileProvider).profile?.profileId ?? '';
    final theme = Theme.of(context);
    final bg = theme.scaffoldBackgroundColor;

    ref.listen(commentsProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.35,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, sheetScrollController) {
        return Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // ── Handle + header ─────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.grey,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Comments',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
              const Divider(height: 1),

              // ── Comments list ────────────────────────────────────
              Expanded(
                child: commentsState.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : commentsState.comments.isEmpty
                    ? _EmptyComments(theme: theme)
                    : ListView.builder(
                        controller: sheetScrollController,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: commentsState.comments.length,
                        itemBuilder: (_, i) => _CommentTile(
                          comment: commentsState.comments[i],
                          currentProfileId: profileId,
                        ),
                      ),
              ),

              // ── Input bar ────────────────────────────────────────
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  MediaQuery.of(context).viewInsets.bottom +
                      MediaQuery.of(context).padding.bottom +
                      8,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  border: Border(top: BorderSide(color: AppColors.grey)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _submit(profileId),
                        decoration: InputDecoration(
                          hintText: 'Add a comment…',
                          filled: true,
                          fillColor: AppColors.grey.withValues(alpha: 0.35),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: commentsState.isSubmitting
                          ? null
                          : () => _submit(profileId),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: commentsState.isSubmitting
                              ? AppColors.grey
                              : AppColors.brand,
                          shape: BoxShape.circle,
                        ),
                        child: commentsState.isSubmitting
                            ? const Padding(
                                padding: EdgeInsets.all(10),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.arrow_upward_rounded,
                                color: AppColors.black,
                                size: 20,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Empty state ──────────────────────────────────────────────────────────────

class _EmptyComments extends StatelessWidget {
  const _EmptyComments({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.chat_bubble_outline_rounded,
            size: 48,
            color: AppColors.grey,
          ),
          const SizedBox(height: 12),
          Text(
            'No comments yet',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Be the first to comment',
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.grey),
          ),
        ],
      ),
    );
  }
}

// ─── Comment tile ─────────────────────────────────────────────────────────────

class _CommentTile extends ConsumerWidget {
  const _CommentTile({
    required this.comment,
    required this.currentProfileId,
  });

  final CommentModel comment;
  final String currentProfileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final canDelete = comment.canDelete(currentProfileId);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar — tap to view author's public profile
          GestureDetector(
            onTap: () => context.pushNamed(
              RouteNames.publicProfile,
              pathParameters: {'id': comment.authorId},
            ),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.brandLight,
              backgroundImage: comment.authorAvatarUrl != null
                  ? CachedNetworkImageProvider(comment.authorAvatarUrl!)
                  : null,
              child: comment.authorAvatarUrl == null
                  ? Text(
                      (comment.authorName?.isNotEmpty == true)
                          ? comment.authorName![0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.brandDark,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 10),

          // Name + content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pushNamed(
                        RouteNames.publicProfile,
                        pathParameters: {'id': comment.authorId},
                      ),
                      child: Text(
                        comment.authorName ?? 'Anonymous',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat('d MMM').format(comment.createdAt.toLocal()),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(comment.content, style: theme.textTheme.bodySmall),
              ],
            ),
          ),

          // Action: delete own or report others
          const SizedBox(width: 8),
          if (canDelete)
            GestureDetector(
              onTap: () =>
                  ref.read(commentsProvider.notifier).deleteComment(comment.id),
              child: const Icon(Icons.close, size: 16, color: AppColors.greyDark),
            )
          else
            GestureDetector(
              onTap: () => ReportSheet.show(
                context,
                reporterId: currentProfileId,
                contentType: ContentType.comment,
                targetId: comment.id,
              ),
              child: const Icon(
                Icons.flag_outlined,
                size: 16,
                color: AppColors.greyDark,
              ),
            ),
        ],
      ),
    );
  }
}
