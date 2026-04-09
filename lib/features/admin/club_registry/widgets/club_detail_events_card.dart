/// Club Detail Modal — Events card with carousel pagination.
///
/// Extracted from `club_detail_modal.dart` to reduce file size.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/club_detail_providers.dart';
import 'club_detail_tokens.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Events card
// ─────────────────────────────────────────────────────────────────────────────

class ClubDetailEventsCard extends ConsumerWidget {
  const ClubDetailEventsCard({
    super.key,
    required this.clubId,
    required this.page,
    required this.onPrev,
    required this.onNext,
  });

  final String clubId;
  final int page;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(clubEventsProvider(clubId));

    return ClubDetailCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Row(
              children: [
                const Text(
                  'Recent Events',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: kDetailText,
                  ),
                ),
                const Spacer(),
                // Prev / next
                _NavBtn(icon: Icons.chevron_left, onTap: page > 0 ? onPrev : null),
                const SizedBox(width: 4),
                _NavBtn(icon: Icons.chevron_right, onTap: onNext),
              ],
            ),
          ),

          const Divider(height: 1, color: kDetailDivider),

          eventsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(
                  color: kDetailBrand,
                  strokeWidth: 2,
                ),
              ),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Error: $e',
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ),
            data: (events) {
              if (events.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'No events found.',
                      style: TextStyle(color: kDetailSubtext, fontSize: 13),
                    ),
                  ),
                );
              }

              final idx = page.clamp(0, events.length - 1);
              final event = events[idx];

              return Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: kDetailCardHigh,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: kDetailDivider),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: kDetailText,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 11,
                                  color: kDetailSubtext.withValues(alpha: 0.7),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  DateFormat('MMM d, yyyy').format(event.startTime),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: kDetailSubtext,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Icon(
                                  Icons.schedule_outlined,
                                  size: 11,
                                  color: kDetailSubtext.withValues(alpha: 0.7),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  DateFormat('hh:mm a').format(event.startTime),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: kDetailSubtext,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _EventStatusBadge(status: event.status),
                    ],
                  ),
                ),
              );
            },
          ),

          // View All Events button
          InkWell(
            onTap: () {},
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              decoration: BoxDecoration(
                color: kDetailBrandDark.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: kDetailBrand.withValues(alpha: 0.3)),
              ),
              child: const Center(
                child: Text(
                  'View All Events',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kDetailBrand,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Nav button
// ─────────────────────────────────────────────────────────────────────────────

class _NavBtn extends StatelessWidget {
  const _NavBtn({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: enabled ? kDetailCardHigh : kDetailCard,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: kDetailDivider),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? kDetailText : kDetailSubtext.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Event status badge
// ─────────────────────────────────────────────────────────────────────────────

class _EventStatusBadge extends StatelessWidget {
  const _EventStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status.toLowerCase()) {
      'approved' || 'published' => (AppColors.success, 'approved'),
      'pending_approval' => (AppColors.warning, 'pending'),
      'rejected' || 'cancelled' => (AppColors.danger, status),
      'completed' => (kDetailBrand, 'completed'),
      _ => (kDetailSubtext, status),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.check_circle_outline, size: 11, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
