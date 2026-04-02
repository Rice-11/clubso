/// Moderator Post Card — Admin Live Feed Widget.
///
/// Presentational card showing a post's content alongside an elevated
/// "Admin Controls" action strip for Trace Identity and Take Down operations.
/// The amber footer visually separates admin-only actions from post content.
library;

import 'package:flutter/material.dart';

import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/features/mobile/social/models/post_model.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
const _kCardBorder   = Color(0xFFE2E8F0);  // slate-200
const _kBodyText     = Color(0xFF0F172A);  // slate-900
const _kSubText      = Color(0xFF64748B);  // slate-500
const _kMeta         = Color(0xFF94A3B8);  // slate-400
const _kAdminBg      = Color(0xFFFFFBEB);  // amber-50
const _kAdminBorder  = Color(0xFFFCD34D);  // amber-300
const _kAdminLabel   = Color(0xFFB45309);  // amber-700
const _kTraceBtn     = Color(0xFF3730A3);  // indigo-800
const _kLikeColor    = Color(0xFFE11D48);  // rose-600   — like heart
const _kCommentColor = Color(0xFF2563EB);  // blue-600   — comment bubble
const _kEngageBorder = Color(0xFFE2E8F0);  // slate-200  — engagement divider
// ─────────────────────────────────────────────────────────────────────────────

/// A social-style post card with an admin action strip at the bottom.
///
/// Purely presentational — all logic lives in [LiveCampusFeedScreen].
class ModeratorPostCard extends StatelessWidget {
  const ModeratorPostCard({
    super.key,
    required this.post,
    required this.onTrace,
    required this.onTakeDown,
    this.isTracing = false,
    this.isTakingDown = false,
  });

  final PostModel post;
  final VoidCallback onTrace;
  final VoidCallback onTakeDown;
  final bool isTracing;
  final bool isTakingDown;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kCardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(post: post),
          _CardContent(post: post),
          _EngagementBar(post: post),
          _AdminActionsStrip(
            post: post,
            onTrace: onTrace,
            onTakeDown: onTakeDown,
            isTracing: isTracing,
            isTakingDown: isTakingDown,
          ),
        ],
      ),
    );
  }
}

// ── Card Header ───────────────────────────────────────────────────────────────

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.post});
  final PostModel post;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ClubAvatar(logoUrl: post.clubLogoUrl, name: post.clubName ?? '?'),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Club name row
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        post.clubName ?? 'Unknown Club',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _kBodyText,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (post.clubName == 'University Administration') ...[
                      const SizedBox(width: 6),
                      const _SystemChip(),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                // Type + timestamp row
                Row(
                  children: [
                    _PostTypeChip(type: post.postType),
                    const SizedBox(width: 8),
                    Text(
                      _timeAgo(post.createdAt),
                      style: const TextStyle(fontSize: 11, color: _kMeta),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Right-side badges
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (post.isPinned) const _PinnedChip(),
              if (post.moderationStatus == ModerationStatus.flaggedByMl)
                const _StatusChip(label: 'ML FLAG', color: Color(0xFFD97706)),
              if (post.moderationStatus == ModerationStatus.pendingReview)
                const _StatusChip(label: 'PENDING', color: _kMeta),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Card Content ──────────────────────────────────────────────────────────────

class _CardContent extends StatelessWidget {
  const _CardContent({required this.post});
  final PostModel post;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            post.caption,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _kBodyText,
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          if (post.posterName != null) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => _showAuthorDialog(context, post),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 13,
                    color: _kMeta,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'by ${post.posterName}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: _kSubText,
                      decoration: TextDecoration.underline,
                      decorationColor: _kMeta,
                      decorationStyle: TextDecorationStyle.dotted,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.open_in_new_rounded,
                    size: 10,
                    color: _kMeta,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Admin Actions Strip ───────────────────────────────────────────────────────

class _AdminActionsStrip extends StatelessWidget {
  const _AdminActionsStrip({
    required this.post,
    required this.onTrace,
    required this.onTakeDown,
    required this.isTracing,
    required this.isTakingDown,
  });

  final PostModel post;
  final VoidCallback onTrace;
  final VoidCallback onTakeDown;
  final bool isTracing;
  final bool isTakingDown;

  @override
  Widget build(BuildContext context) {
    final disabled = isTracing || isTakingDown;

    return Container(
      decoration: const BoxDecoration(
        color: _kAdminBg,
        border: Border(top: BorderSide(color: _kAdminBorder, width: 1.5)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          // "ADMIN" pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: _kAdminLabel.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.admin_panel_settings_rounded,
                  size: 10,
                  color: _kAdminLabel,
                ),
                const SizedBox(width: 4),
                Text(
                  'ADMIN',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: _kAdminLabel,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),

          // ── Trace Identity ──────────────────────────────────────────────
          SizedBox(
            height: 32,
            child: FilledButton.icon(
              onPressed: disabled ? null : onTrace,
              icon: isTracing
                  ? const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.manage_search_rounded, size: 15),
              label: Text(isTracing ? 'Tracing...' : 'Trace Identity'),
              style: FilledButton.styleFrom(
                backgroundColor: _kTraceBtn,
                disabledBackgroundColor: _kTraceBtn.withValues(alpha: 0.4),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // ── Take Down ───────────────────────────────────────────────────
          SizedBox(
            height: 32,
            child: OutlinedButton.icon(
              onPressed: disabled ? null : onTakeDown,
              icon: isTakingDown
                  ? SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.danger,
                      ),
                    )
                  : const Icon(Icons.gpp_bad_rounded, size: 15),
              label: Text(isTakingDown ? 'Removing...' : 'Take Down'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: BorderSide(color: AppColors.danger.withValues(alpha: 0.65)),
                disabledForegroundColor: AppColors.danger.withValues(alpha: 0.4),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helper Widgets ────────────────────────────────────────────────────────────

class _ClubAvatar extends StatelessWidget {
  const _ClubAvatar({required this.logoUrl, required this.name});
  final String? logoUrl;
  final String name;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 20,
      backgroundColor: const Color(0xFFE2E8F0),
      backgroundImage: logoUrl != null ? NetworkImage(logoUrl!) : null,
      child: logoUrl == null
          ? Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
              ),
            )
          : null,
    );
  }
}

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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        type.displayLabel.toUpperCase(),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: _color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _SystemChip extends StatelessWidget {
  const _SystemChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_rounded, size: 9, color: AppColors.info),
          const SizedBox(width: 3),
          Text(
            'SYSTEM',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: AppColors.info,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _PinnedChip extends StatelessWidget {
  const _PinnedChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.award.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.push_pin_rounded, size: 9, color: AppColors.award),
          const SizedBox(width: 3),
          Text(
            'PINNED',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: AppColors.award,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: color,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

// ── Engagement bar ────────────────────────────────────────────────────────────

/// Thin metrics strip showing like and comment counts between post body
/// and the admin action strip. Gives moderators engagement context before
/// making a take-down decision.
class _EngagementBar extends StatelessWidget {
  const _EngagementBar({required this.post});
  final PostModel post;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: _kEngageBorder),
        ),
      ),
      child: Row(
        children: [
          _EngageStat(
            icon: Icons.favorite_rounded,
            count: post.likeCount,
            color: _kLikeColor,
          ),
          const SizedBox(width: 18),
          _EngageStat(
            icon: Icons.chat_bubble_rounded,
            count: post.commentCount,
            color: _kCommentColor,
          ),
        ],
      ),
    );
  }
}

class _EngageStat extends StatelessWidget {
  const _EngageStat({
    required this.icon,
    required this.count,
    required this.color,
  });

  final IconData icon;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color.withValues(alpha: 0.75)),
        const SizedBox(width: 5),
        Text(
          count.toString(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _kSubText,
          ),
        ),
      ],
    );
  }
}

// ── Author dialog ─────────────────────────────────────────────────────────────

void _showAuthorDialog(BuildContext context, PostModel post) {
  final name = post.posterName ?? 'Unknown';
  final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: const Text(
        'Post Author',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              CircleAvatar(
                radius: 26,
                backgroundColor: const Color(0xFFE2E8F0),
                backgroundImage: post.posterAvatarUrl != null
                    ? NetworkImage(post.posterAvatarUrl!)
                    : null,
                child: post.posterAvatarUrl == null
                    ? Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF64748B),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _kBodyText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Posted via: ${post.clubName ?? 'University Administration'}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _kSubText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB), // amber-50
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFCD34D)), // amber-300
            ),
            child: const Text(
              'For anonymous posts, use Trace Identity below to reveal the verified author from the audit trail.',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFFB45309), // amber-700
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

// ── Time helper ───────────────────────────────────────────────────────────────

String _timeAgo(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[dt.month - 1]} ${dt.day}';
}
