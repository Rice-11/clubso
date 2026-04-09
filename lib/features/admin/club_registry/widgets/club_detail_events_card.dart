/// Club Detail Modal — Events card with scrollable list.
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
    required this.onViewAll,
  });

  final String clubId;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(clubEventsProvider(clubId));

    return ClubDetailCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────────────────────
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Text(
              'Recent Events',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: kDetailText,
              ),
            ),
          ),

          const Divider(height: 1, color: kDetailDivider),

          // ── Scrollable event list ─────────────────────────────────────────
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

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: events.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: kDetailDivider),
                itemBuilder: (_, i) => _EventRow(event: events[i]),
              );
            },
          ),

          // ── View All Events button ─────────────────────────────────────────
          const Divider(height: 1, color: kDetailDivider),
          InkWell(
            onTap: onViewAll,
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(12),
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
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
// Event row
// ─────────────────────────────────────────────────────────────────────────────

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});

  final dynamic event;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title as String,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kDetailText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 11,
                      color: kDetailSubtext.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      DateFormat('MMM d, yyyy').format(
                        event.startTime as DateTime,
                      ),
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
                      DateFormat('hh:mm a').format(
                        event.startTime as DateTime,
                      ),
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
          _EventStatusBadge(status: event.status as String),
        ],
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
