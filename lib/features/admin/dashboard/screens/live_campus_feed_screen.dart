/// Live Campus Feed Screen — Admin System-Wide Moderation View.
///
/// Mirrors the student social feed but adds elevated admin controls on every
/// post card: Trace Identity (God Mode), Take Down, plus for university
/// announcements: Unpin and Retire (soft-delete).
///
/// Dark theme to match the admin website aesthetic.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/features/admin/dashboard/providers/live_feed_provider.dart';
import 'package:clubso/features/admin/dashboard/services/identity_reveal_service.dart';
import 'package:clubso/features/admin/dashboard/widgets/moderator_post_card.dart';
import 'package:clubso/features/admin/moderation/presentation/widgets/post_details_dialog.dart';
import 'package:clubso/features/mobile/social/models/post_model.dart';
import 'package:clubso/features/mobile/social/repositories/social_repository.dart';
import 'package:clubso/core/constants/supabase_constants.dart';
import 'package:clubso/core/services/supabase_service.dart';

// ── Design tokens ──────────────────────────────────────────────────────────────
const _kPageBg   = Color(0xFF0D1117);   // github-dark
const _kHeaderBg = Color(0xFF161B22);   // github-dark-canvas-subtle
const _kHeaderBorder = Color(0xFF30363D);
const _kBodyText = Color(0xFFE6EDF3);
const _kSubText  = Color(0xFF8B949E);
// ──────────────────────────────────────────────────────────────────────────────

/// System-wide post moderation screen.
///
/// State management:
///   [_tracingIds]    — IDs of posts currently being traced (loading state).
///   [_takingDownIds] — IDs of posts currently being removed (loading state).
///   [_unpinningIds]  — IDs of posts being unpinned.
///   [_deletingIds]   — IDs of university announcements being retired.
///
/// After any moderation action, [liveFeedProvider] is invalidated so the list
/// reflects the current state without a full screen rebuild.
class LiveCampusFeedScreen extends ConsumerStatefulWidget {
  const LiveCampusFeedScreen({super.key});

  @override
  ConsumerState<LiveCampusFeedScreen> createState() =>
      _LiveCampusFeedScreenState();
}

class _LiveCampusFeedScreenState extends ConsumerState<LiveCampusFeedScreen> {
  final Set<String> _tracingIds    = {};
  final Set<String> _takingDownIds = {};
  final Set<String> _unpinningIds  = {};
  final Set<String> _deletingIds   = {};

  // ── Trace Identity ──────────────────────────────────────────────────────────

  Future<void> _traceIdentity(PostModel post) async {
    setState(() => _tracingIds.add(post.id));
    try {
      final identity = await IdentityRevealService.instance.revealIdentity(
        post.id,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _IdentityRevealDialog(identity: identity),
      );
    } catch (e) {
      if (!mounted) return;
      _showError('Trace failed: ${e.toString().replaceAll('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _tracingIds.remove(post.id));
    }
  }

  // ── Take Down ───────────────────────────────────────────────────────────────

  Future<void> _takeDown(PostModel post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _TakeDownConfirmDialog(postTitle: post.caption),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _takingDownIds.add(post.id));
    try {
      await SocialRepository.instance.updatePostModerationStatus(
        postId: post.id,
        status: ModerationStatus.reviewedHidden,
      );
      if (!mounted) return;
      ref.invalidate(liveFeedProvider);
      _showSuccess('"${post.caption}" has been removed from the platform.');
    } catch (e) {
      if (!mounted) return;
      _showError('Take down failed: ${e.toString().replaceAll('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _takingDownIds.remove(post.id));
    }
  }

  // ── Unpin ───────────────────────────────────────────────────────────────────

  Future<void> _unpinPost(PostModel post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _UnpinConfirmDialog(postTitle: post.caption),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _unpinningIds.add(post.id));
    try {
      await SupabaseService.from(Tables.posts)
          .update({'is_pinned': false})
          .eq('id', post.id);
      if (!mounted) return;
      ref.invalidate(liveFeedProvider);
      _showSuccess('"${post.caption}" has been unpinned.');
    } catch (e) {
      if (!mounted) return;
      _showError('Unpin failed: ${e.toString().replaceAll('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _unpinningIds.remove(post.id));
    }
  }

  // ── Retire (soft-delete university announcement) ────────────────────────────

  Future<void> _retirePost(PostModel post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _RetireConfirmDialog(postTitle: post.caption),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingIds.add(post.id));
    try {
      await SocialRepository.instance.updatePostModerationStatus(
        postId: post.id,
        status: ModerationStatus.reviewedHidden,
      );
      if (!mounted) return;
      ref.invalidate(liveFeedProvider);
      _showSuccess('"${post.caption}" has been retired.');
    } catch (e) {
      if (!mounted) return;
      _showError('Retire failed: ${e.toString().replaceAll('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _deletingIds.remove(post.id));
    }
  }

  // ── Snackbars ───────────────────────────────────────────────────────────────

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final feedAsync = ref.watch(liveFeedProvider);

    return Container(
      color: _kPageBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FeedHeader(
            onRefresh: () => ref.invalidate(liveFeedProvider),
          ),
          Expanded(
            child: feedAsync.when(
              loading: () => const _LoadingState(),
              error: (e, _) => _ErrorState(
                error: e.toString().replaceAll('Exception: ', ''),
                onRetry: () => ref.invalidate(liveFeedProvider),
              ),
              data: (posts) => posts.isEmpty
                  ? const _EmptyState()
                  : _FeedList(
                      posts: posts,
                      tracingIds: _tracingIds,
                      takingDownIds: _takingDownIds,
                      unpinningIds: _unpinningIds,
                      deletingIds: _deletingIds,
                      onTrace: _traceIdentity,
                      onTakeDown: _takeDown,
                      onUnpin: _unpinPost,
                      onRetire: _retirePost,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Feed Header ───────────────────────────────────────────────────────────────

class _FeedHeader extends StatelessWidget {
  const _FeedHeader({required this.onRefresh});
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _kHeaderBg,
        border: Border(
          bottom: BorderSide(color: _kHeaderBorder),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 20, 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.info.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.info.withValues(alpha: 0.3),
                width: 0.8,
              ),
            ),
            child: Icon(
              Icons.feed_rounded,
              color: AppColors.info,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Live Campus Feed',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _kBodyText,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'System-wide post monitor — newest first',
                  style: TextStyle(
                    fontSize: 12,
                    color: _kSubText,
                  ),
                ),
              ],
            ),
          ),
          // Elevated privileges badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFB45309).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xFFD97706).withValues(alpha: 0.4),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 13,
                  color: Color(0xFFD97706),
                ),
                SizedBox(width: 5),
                Text(
                  'ELEVATED PRIVILEGES',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFD97706),
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh feed',
            style: IconButton.styleFrom(
              foregroundColor: _kSubText,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Feed List ─────────────────────────────────────────────────────────────────

class _FeedList extends StatelessWidget {
  const _FeedList({
    required this.posts,
    required this.tracingIds,
    required this.takingDownIds,
    required this.unpinningIds,
    required this.deletingIds,
    required this.onTrace,
    required this.onTakeDown,
    required this.onUnpin,
    required this.onRetire,
  });

  final List<PostModel> posts;
  final Set<String> tracingIds;
  final Set<String> takingDownIds;
  final Set<String> unpinningIds;
  final Set<String> deletingIds;
  final Future<void> Function(PostModel) onTrace;
  final Future<void> Function(PostModel) onTakeDown;
  final Future<void> Function(PostModel) onUnpin;
  final Future<void> Function(PostModel) onRetire;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => showPostDetailsDialog(context, post),
          child: ModeratorPostCard(
            post: post,
            isTracing: tracingIds.contains(post.id),
            isTakingDown: takingDownIds.contains(post.id),
            isUnpinning: unpinningIds.contains(post.id),
            isDeleting: deletingIds.contains(post.id),
            onTrace: () => onTrace(post),
            onTakeDown: () => onTakeDown(post),
            // Unpin: only offered for pinned posts
            onUnpin: post.isPinned ? () => onUnpin(post) : null,
            // Retire: only offered for university announcements
            onDelete: post.isUniversityAnnouncement
                ? () => onRetire(post)
                : null,
          ),
        );
      },
    );
  }
}

// ── Loading / Error / Empty States ────────────────────────────────────────────

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.info),
          const SizedBox(height: 16),
          const Text(
            'Loading campus feed...',
            style: TextStyle(fontSize: 13, color: _kSubText),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});
  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.danger),
            const SizedBox(height: 16),
            const Text(
              'Failed to load feed',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _kBodyText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: _kSubText),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.info),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox_rounded, size: 48, color: Color(0xFF30363D)),
          SizedBox(height: 16),
          Text(
            'No active posts',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF6E7681),
            ),
          ),
          SizedBox(height: 6),
          Text(
            'The platform has no content to moderate right now.',
            style: TextStyle(fontSize: 12, color: Color(0xFF484F58)),
          ),
        ],
      ),
    );
  }
}

// ── Take Down Confirmation Dialog ─────────────────────────────────────────────

class _TakeDownConfirmDialog extends StatelessWidget {
  const _TakeDownConfirmDialog({required this.postTitle});
  final String postTitle;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1C2128),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFF30363D)),
      ),
      icon: Icon(Icons.gpp_bad_rounded, color: AppColors.danger, size: 36),
      title: const Text(
        'Take Down Post?',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 17,
          color: Color(0xFFE6EDF3),
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'This will immediately hide the post from all students and flag it as removed.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF8B949E)),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF21262D),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF30363D)),
            ),
            child: Text(
              '"$postTitle"',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: Color(0xFFE6EDF3),
              ),
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFF8B949E)),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.delete_forever_rounded, size: 16),
          label: const Text('Take Down'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Unpin Confirmation Dialog ──────────────────────────────────────────────────

class _UnpinConfirmDialog extends StatelessWidget {
  const _UnpinConfirmDialog({required this.postTitle});
  final String postTitle;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1C2128),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFF30363D)),
      ),
      icon: const Icon(
        Icons.push_pin_outlined,
        color: Color(0xFFF59E0B),
        size: 36,
      ),
      title: const Text(
        'Unpin Post?',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 17,
          color: Color(0xFFE6EDF3),
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'This post will no longer appear pinned at the top of the feed. Students can still see it in chronological order.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF8B949E)),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF21262D),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF30363D)),
            ),
            child: Text(
              '"$postTitle"',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: Color(0xFFE6EDF3),
              ),
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFF8B949E)),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.push_pin_outlined, size: 16),
          label: const Text('Unpin'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFF59E0B),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Retire Confirmation Dialog ─────────────────────────────────────────────────

class _RetireConfirmDialog extends StatelessWidget {
  const _RetireConfirmDialog({required this.postTitle});
  final String postTitle;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1C2128),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFF30363D)),
      ),
      icon: const Icon(
        Icons.archive_outlined,
        color: Color(0xFFDA3633),
        size: 36,
      ),
      title: const Text(
        'Retire Announcement?',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 17,
          color: Color(0xFFE6EDF3),
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'This announcement has served its purpose and will be hidden from the student feed. The record is preserved for audit purposes.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF8B949E)),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF21262D),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF30363D)),
            ),
            child: Text(
              '"$postTitle"',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: Color(0xFFE6EDF3),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF238636).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xFF238636).withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_rounded,
                  size: 13,
                  color: Color(0xFF3FB950),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Soft delete — record preserved in audit trail.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF3FB950),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFF8B949E)),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.archive_rounded, size: 16),
          label: const Text('Retire'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFDA3633),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Identity Reveal Dialog ("Classified" UI) ──────────────────────────────────

class _IdentityRevealDialog extends StatelessWidget {
  const _IdentityRevealDialog({required this.identity});
  final RevealedIdentity identity;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 480,
        decoration: BoxDecoration(
          color: const Color(0xFF0D1117),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF30363D), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.6),
              blurRadius: 32,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Classified Header ────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
              decoration: const BoxDecoration(
                color: Color(0xFF161B22),
                borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                border: Border(
                  bottom: BorderSide(color: Color(0xFFDA3633), width: 2),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDA3633).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.fingerprint_rounded,
                      color: Color(0xFFDA3633),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CLASSIFIED — IDENTITY REVEALED',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFDA3633),
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'God Mode — Administrative Trace Result',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Identity Fields ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _IdentityRow(
                    label: 'Full Name',
                    value: identity.fullName,
                    icon: Icons.badge_rounded,
                    highlight: true,
                  ),
                  _IdentityRow(
                    label: 'Email',
                    value: identity.email,
                    icon: Icons.alternate_email_rounded,
                  ),
                  _IdentityRow(
                    label: 'Student ID',
                    value: identity.studentId.isEmpty
                        ? '(no student record)'
                        : identity.studentId,
                    icon: Icons.school_rounded,
                  ),
                  _IdentityRow(
                    label: 'Source',
                    value: identity.sourceTable,
                    icon: Icons.table_chart_rounded,
                  ),
                  _IdentityRow(
                    label: 'Profile UUID',
                    value: identity.creatorId,
                    icon: Icons.tag_rounded,
                    monospace: true,
                  ),
                ],
              ),
            ),

            // ── Audit Notice ─────────────────────────────────────────────
            Container(
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF238636).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF238636).withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.verified_user_rounded,
                    size: 14,
                    color: Color(0xFF3FB950),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This action has been permanently recorded in the audit trail.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Actions ──────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 40,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.lock_rounded, size: 15),
                  label: const Text('Acknowledge & Close'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF21262D),
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF30363D)),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdentityRow extends StatelessWidget {
  const _IdentityRow({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
    this.monospace = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool highlight;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFFDA3633).withValues(alpha: 0.08)
            : const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlight
              ? const Color(0xFFDA3633).withValues(alpha: 0.25)
              : const Color(0xFF30363D),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: const Color(0xFF8B949E)),
          const SizedBox(width: 10),
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.45),
                letterSpacing: 0.2,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: monospace ? 11 : 13,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
                color: highlight
                    ? const Color(0xFFF0F6FC)
                    : Colors.white.withValues(alpha: 0.85),
                fontFamily: monospace ? 'monospace' : null,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
