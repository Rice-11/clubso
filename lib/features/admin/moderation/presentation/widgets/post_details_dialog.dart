/// Post Details Dialog — Full-Fidelity Admin Post Inspector.
///
/// Displays a post's full content in a wide, desktop-optimised dialog using
/// the "Instagram Web" side-by-side pattern:
///   Left  (60%) — dark image/gallery pane with BoxFit.contain.
///   Right (40%) — author header, caption, comments list, footer.
///
/// Also exposes an "Admin Action" delete button at the top-right corner
/// that hides the post via [SocialRepository.updatePostModerationStatus].
library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../mobile/social/models/comment_model.dart';
import '../../../../mobile/social/models/post_model.dart';
import '../../../../mobile/social/repositories/social_repository.dart';
import '../../../dashboard/providers/live_feed_provider.dart';
import '../../providers/post_comments_provider.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
const _kDarkBg       = Color(0xFF0F1117); // image pane background
const _kPanelBg      = Color(0xFF1A1F2E); // detail pane background
const _kSurface      = Color(0xFF242937); // comment row background
const _kBorder       = Color(0xFF2E3548); // dividers / borders
const _kTextPrimary  = Color(0xFFF0F4FF); // bright text
const _kTextSecondary= Color(0xFF8892A8); // secondary / meta text
// ─────────────────────────────────────────────────────────────────────────────

/// Opens the full-screen post inspector dialog.
Future<void> showPostDetailsDialog(
  BuildContext context,
  PostModel post,
) => showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => PostDetailsDialog(post: post),
    );

/// The full-fidelity Post Inspector dialog.
class PostDetailsDialog extends ConsumerWidget {
  const PostDetailsDialog({required this.post, super.key});

  final PostModel post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 940, maxHeight: 640),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            children: [
              // ── Top bar ────────────────────────────────────────────────────
              _TopBar(post: post, ref: ref),
              // ── Body ───────────────────────────────────────────────────────
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Left – media pane (60%)
                    Flexible(
                      flex: 6,
                      child: _MediaPane(post: post),
                    ),
                    // Vertical divider
                    Container(width: 1, color: _kBorder),
                    // Right – details pane (40%)
                    Flexible(
                      flex: 4,
                      child: _DetailsPane(post: post),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Top Bar ───────────────────────────────────────────────────────────────────

class _TopBar extends StatefulWidget {
  const _TopBar({required this.post, required this.ref});
  final PostModel post;
  final WidgetRef ref;

  @override
  State<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<_TopBar> {
  bool _deleting = false;

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteConfirmDialog(caption: widget.post.caption),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await SocialRepository.instance.updatePostModerationStatus(
        postId: widget.post.id,
        status: ModerationStatus.reviewedHidden,
      );
      widget.ref.invalidate(liveFeedProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delete failed: $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: const BoxDecoration(
        color: _kPanelBg,
        border: Border(bottom: BorderSide(color: _kBorder)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // Post type chip
          _PostTypeChip(type: widget.post.postType),
          const SizedBox(width: 10),
          // Club name
          Flexible(
            child: Text(
              widget.post.clubName ?? 'Unknown Club',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _kTextPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Spacer(),
          // ADMIN label
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFB45309).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: const Color(0xFFFCD34D).withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.admin_panel_settings_rounded,
                  size: 10,
                  color: const Color(0xFFF59E0B),
                ),
                const SizedBox(width: 4),
                const Text(
                  'ADMIN INSPECTOR',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF59E0B),
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Delete post button
          Tooltip(
            message: 'Delete Post (Admin)',
            child: SizedBox(
              width: 36,
              height: 36,
              child: _deleting
                  ? const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.danger,
                        ),
                      ),
                    )
                  : IconButton(
                      onPressed: _confirmDelete,
                      icon: const Icon(Icons.delete_forever_rounded),
                      color: AppColors.danger,
                      iconSize: 20,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.danger.withValues(alpha: 0.12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: AppColors.danger.withValues(alpha: 0.3)),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 6),
          // Close button
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
            color: _kTextSecondary,
            iconSize: 20,
            tooltip: 'Close',
          ),
        ],
      ),
    );
  }
}

// ── Media Pane (Left Column) ──────────────────────────────────────────────────

class _MediaPane extends StatefulWidget {
  const _MediaPane({required this.post});
  final PostModel post;

  @override
  State<_MediaPane> createState() => _MediaPaneState();
}

class _MediaPaneState extends State<_MediaPane> {
  int _page = 0;
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _hasGallery =>
      widget.post.postType == PostType.gallery &&
      widget.post.galleryUrls.isNotEmpty;

  bool get _hasSingleImage => widget.post.imageUrl != null;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _kDarkBg,
      child: _hasGallery
          ? _buildGallery()
          : _hasSingleImage
              ? _buildSingleImage()
              : _buildNoImage(),
    );
  }

  Widget _buildSingleImage() {
    return CachedNetworkImage(
      imageUrl: widget.post.imageUrl!,
      fit: BoxFit.contain,
      placeholder: (context, url) => const Center(
        child: CircularProgressIndicator(color: AppColors.brand, strokeWidth: 2),
      ),
      errorWidget: (context, url, err) => _buildNoImage(),
    );
  }

  Widget _buildGallery() {
    final urls = widget.post.galleryUrls;
    return Stack(
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: urls.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (context, i) => CachedNetworkImage(
            imageUrl: urls[i],
            fit: BoxFit.contain,
            placeholder: (context, url) => const Center(
              child: CircularProgressIndicator(color: AppColors.brand, strokeWidth: 2),
            ),
          ),
        ),
        // Dot indicator
        Positioned(
          bottom: 16,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(urls.length, (i) {
              final active = i == _page;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? AppColors.brand : _kTextSecondary,
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
        ),
        // Arrows
        if (urls.length > 1) ...[
          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: _NavArrow(
                icon: Icons.chevron_left_rounded,
                onTap: _page > 0
                    ? () => _controller.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        )
                    : null,
              ),
            ),
          ),
          Positioned(
            right: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: _NavArrow(
                icon: Icons.chevron_right_rounded,
                onTap: _page < urls.length - 1
                    ? () => _controller.nextPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        )
                    : null,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNoImage() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_not_supported_outlined, size: 52, color: _kTextSecondary.withValues(alpha: 0.4)),
          const SizedBox(height: 12),
          Text(
            'No image attached',
            style: TextStyle(
              fontSize: 13,
              color: _kTextSecondary.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavArrow extends StatelessWidget {
  const _NavArrow({required this.icon, this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: onTap != null ? 1.0 : 0.25,
        duration: const Duration(milliseconds: 150),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.black54,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24),
          ),
          child: Icon(icon, color: _kTextPrimary, size: 20),
        ),
      ),
    );
  }
}

// ── Details Pane (Right Column) ───────────────────────────────────────────────

class _DetailsPane extends ConsumerWidget {
  const _DetailsPane({required this.post});
  final PostModel post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final commentsAsync = ref.watch(postCommentsProvider(post.id));

    return Container(
      color: _kPanelBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Author header ─────────────────────────────────────────────────
          _AuthorHeader(post: post),
          const Divider(height: 1, thickness: 1, color: _kBorder),

          // ── Caption ───────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Text(
              post.caption,
              style: const TextStyle(
                fontSize: 14,
                color: _kTextPrimary,
                height: 1.55,
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: _kBorder),

          // ── Comments header ───────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble_outline_rounded, size: 13, color: _kTextSecondary),
                const SizedBox(width: 6),
                Text(
                  'Comments (${post.commentCount})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _kTextSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),

          // ── Comments list ─────────────────────────────────────────────────
          Expanded(
            child: commentsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.info, strokeWidth: 2),
              ),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Failed to load comments:\n$e',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: _kTextSecondary),
                  ),
                ),
              ),
              data: (comments) => comments.isEmpty
                  ? const _EmptyComments()
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      itemCount: comments.length,
                      separatorBuilder: (context, i) => const SizedBox(height: 1),
                      itemBuilder: (context, i) => _CommentRow(comment: comments[i]),
                    ),
            ),
          ),

          // ── Footer ────────────────────────────────────────────────────────
          const Divider(height: 1, thickness: 1, color: _kBorder),
          _Footer(post: post),
        ],
      ),
    );
  }
}

// ── Author Header ─────────────────────────────────────────────────────────────

class _AuthorHeader extends StatelessWidget {
  const _AuthorHeader({required this.post});
  final PostModel post;

  @override
  Widget build(BuildContext context) {
    final name = post.posterName ?? post.clubName ?? 'Unknown';
    final avatarUrl = post.posterAvatarUrl ?? post.clubLogoUrl;
    final timeStr = _formatTimestamp(post.createdAt);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.brandLight,
            backgroundImage: avatarUrl != null
                ? CachedNetworkImageProvider(avatarUrl)
                : null,
            child: avatarUrl == null
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandDark,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _kTextPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  timeStr,
                  style: const TextStyle(fontSize: 11, color: _kTextSecondary),
                ),
              ],
            ),
          ),
          if (post.isPinned)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Icon(Icons.push_pin_rounded, size: 13, color: AppColors.award),
            ),
        ],
      ),
    );
  }
}

// ── Comment Row ───────────────────────────────────────────────────────────────

class _CommentRow extends StatelessWidget {
  const _CommentRow({required this.comment});
  final CommentModel comment;

  @override
  Widget build(BuildContext context) {
    final name = comment.authorName ?? 'User';
    final avatarUrl = comment.authorAvatarUrl;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.brandLight.withValues(alpha: 0.5),
            backgroundImage: avatarUrl != null
                ? CachedNetworkImageProvider(avatarUrl)
                : null,
            child: avatarUrl == null
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandDark,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _kTextPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _formatTimestamp(comment.createdAt),
                      style: const TextStyle(fontSize: 10, color: _kTextSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  comment.content,
                  style: const TextStyle(fontSize: 12, color: _kTextPrimary, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty Comments ────────────────────────────────────────────────────────────

class _EmptyComments extends StatelessWidget {
  const _EmptyComments();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.mode_comment_outlined, size: 36, color: _kTextSecondary.withValues(alpha: 0.35)),
          const SizedBox(height: 10),
          Text(
            'No comments yet',
            style: TextStyle(
              fontSize: 13,
              color: _kTextSecondary.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Footer ────────────────────────────────────────────────────────────────────

class _Footer extends StatelessWidget {
  const _Footer({required this.post});
  final PostModel post;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Like count
          const Icon(Icons.favorite_rounded, size: 15, color: Color(0xFFE0628E)),
          const SizedBox(width: 5),
          Text(
            '${post.likeCount} ${post.likeCount == 1 ? 'like' : 'likes'}',
            style: const TextStyle(fontSize: 12, color: _kTextSecondary),
          ),
          const SizedBox(width: 14),
          // Post ID (small monospace for admin reference)
          Flexible(
            child: Text(
              'ID: ${post.id.substring(0, 8)}…',
              style: TextStyle(
                fontSize: 10,
                color: _kTextSecondary.withValues(alpha: 0.5),
                fontFamily: 'monospace',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Spacer(),
          // Close button
          SizedBox(
            height: 34,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: _kTextSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: _kBorder),
                ),
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              child: const Text('Close'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Post Type Chip ────────────────────────────────────────────────────────────

class _PostTypeChip extends StatelessWidget {
  const _PostTypeChip({required this.type});
  final PostType type;

  Color get _color => switch (type) {
        PostType.announcement => const Color(0xFF3B82F6),
        PostType.update       => const Color(0xFF22C55E),
        PostType.gallery      => const Color(0xFFA855F7),
        PostType.poll         => const Color(0xFFF97316),
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _color.withValues(alpha: 0.3)),
      ),
      child: Text(
        type.displayLabel.toUpperCase(),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: _color,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

// ── Delete Confirmation Dialog ─────────────────────────────────────────────────

class _DeleteConfirmDialog extends StatelessWidget {
  const _DeleteConfirmDialog({required this.caption});
  final String caption;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: _kPanelBg,
      icon: Icon(Icons.delete_forever_rounded, color: AppColors.danger, size: 40),
      title: const Text(
        'Delete Post?',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 17,
          color: _kTextPrimary,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'This will immediately hide the post from all students and flag it as removed by admin.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: _kTextSecondary),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.danger.withValues(alpha: 0.2)),
            ),
            child: Text(
              '"${caption.length > 80 ? '${caption.substring(0, 80)}…' : caption}"',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: _kTextPrimary,
              ),
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: _kTextSecondary),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.delete_forever_rounded, size: 16),
          label: const Text('Delete Post'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: AppColors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

String _formatTimestamp(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return DateFormat('MMM d, yyyy').format(dt);
}
