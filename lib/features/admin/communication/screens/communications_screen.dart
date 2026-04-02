/// Communications Screen — Admin Announcements Management.
///
/// Allows admins to view, compose, and manage university-wide announcements.
/// Displays announcement history with creation dates, pin status, and engagement metrics.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../dashboard/widgets/create_announcement_dialog.dart';
import '../providers/communication_providers.dart';

// ── Design tokens ────────────────────────────────────────────────────────────

const _kAccent = Color(0xFF4F46E5); // indigo-600
const _kAccentBg = Color(0xFFEEF2FF); // indigo-50
const _kOfficialFg = Color(0xFF3730A3); // indigo-800
const _kBorder = Color(0xFFE2E8F0); // slate-200
const _kSubtext = Color(0xFF64748B); // slate-500
const _kText = Color(0xFF0F172A); // slate-900

/// Communications screen for managing official announcements.
class CommunicationsScreen extends ConsumerWidget {
  const CommunicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcementsAsync = ref.watch(announcementsProvider);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────────
          _buildHeader(context, ref),
          const SizedBox(height: 20),

          // ── Content ────────────────────────────────────────────
          Expanded(
            child: announcementsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (err, st) => _buildError(context, err),
              data: (announcements) =>
                  _buildContent(context, ref, announcements),
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════

  Widget _buildHeader(BuildContext context, WidgetRef ref) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.campaign_rounded,
                    size: 28,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Communications',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Manage official university announcements',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.55),
                    ),
              ),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: () => _showComposeDialog(context, ref),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('New Announcement'),
          style: FilledButton.styleFrom(
            backgroundColor: _kAccent,
            foregroundColor: AppColors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }

  void _showComposeDialog(BuildContext context, WidgetRef ref) async {
    final success = await showDialog<bool>(
      context: context,
      builder: (_) => const CreateAnnouncementDialog(),
    );

    if (success == true && context.mounted) {
      // Invalidate the announcements provider to refresh the list
      ref.invalidate(announcementsProvider);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.white,
              ),
              SizedBox(width: 12),
              Text('Announcement published successfully.'),
            ],
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Widget _buildError(BuildContext context, Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 52,
              color: AppColors.danger.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load announcements',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, dynamic items) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _kAccentBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.campaign_rounded,
                size: 38,
                color: _kAccent,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No Announcements Yet',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Your announcements will appear here once published.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.greyDark,
                  ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _showComposeDialog(context, ref),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Create First Announcement'),
              style: FilledButton.styleFrom(
                backgroundColor: _kAccent,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final post = items[index];
            return _AnnouncementCard(
              post: post,
              onUnpin: () => _handleUnpin(context, ref, post.id),
            );
          },
        ),
      ),
    );
  }

  void _handleUnpin(BuildContext context, WidgetRef ref, String postId) async {
    try {
      await ref.read(unpinAnnouncementProvider)(postId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Announcement unpinned.'),
            backgroundColor: AppColors.greyDark,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to unpin: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}

// ── Announcement Card ──────────────────────────────────────────────────────

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.post,
    required this.onUnpin,
  });

  final dynamic post; // PostModel
  final VoidCallback onUnpin;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isPinned = post.isPinned as bool? ?? false;
    final createdAt = post.createdAt as DateTime;
    final dateStr = DateFormat('MMM d, yyyy').format(createdAt);
    final timeStr = DateFormat('hh:mm a').format(createdAt);

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header row: title + pinned badge ─────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.caption as String,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _kText,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$dateStr at $timeStr',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _kSubtext,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (isPinned)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _kAccentBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _kAccent.withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.push_pin_rounded,
                        size: 12,
                        color: _kAccent,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'PINNED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _kAccent,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 10),

          // ── Divider ────────────────────────────────────────────
          Divider(height: 1, color: colorScheme.outlineVariant),

          const SizedBox(height: 10),

          // ── Engagement row ─────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.favorite_rounded,
                      size: 13,
                      color: const Color(0xFFE11D48),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${post.likeCount ?? 0}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _kSubtext,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Icon(
                      Icons.chat_bubble_rounded,
                      size: 13,
                      color: const Color(0xFF2563EB),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${post.commentCount ?? 0}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _kSubtext,
                      ),
                    ),
                  ],
                ),
              ),
              // Unpin button (if pinned)
              if (isPinned)
                OutlinedButton.icon(
                  onPressed: onUnpin,
                  icon: const Icon(Icons.close_rounded, size: 14),
                  label: const Text('Unpin'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kSubtext,
                    side: BorderSide(color: _kSubtext.withValues(alpha: 0.4)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
