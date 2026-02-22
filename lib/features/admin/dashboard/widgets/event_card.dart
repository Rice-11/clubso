/// Event card widget for the Admin Event Queue.
///
/// Displays a pending event with its conflict status, venue/time details,
/// and Approve/Reject action buttons.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../edge/venue_engine/event_with_conflict.dart';
import 'conflict_badge.dart';

/// A card displaying a single pending event with conflict information.
class EventCard extends StatelessWidget {
  /// The event enriched with conflict data.
  final EventWithConflict eventWithConflict;

  /// Called when the admin taps Approve.
  final VoidCallback? onApprove;

  /// Called when the admin taps Reject.
  final VoidCallback? onReject;

  /// Whether actions are currently processing.
  final bool isLoading;

  const EventCard({
    super.key,
    required this.eventWithConflict,
    this.onApprove,
    this.onReject,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final event = eventWithConflict.event;
    final dateFormat = DateFormat('MMM d, yyyy');
    final timeFormat = DateFormat('hh:mm a');

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.15),
        ),
      ),
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Title & Status ──────────────────────────
            Row(
              children: [
                Expanded(
                  child: Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Pending',
                    style: TextStyle(
                      color: AppColors.warning,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // ── Date & Time ─────────────────────────────
            Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 15,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 6),
                Text(
                  dateFormat.format(event.startTime),
                  style: TextStyle(fontSize: 13, color: AppColors.greyDark),
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.schedule_rounded,
                  size: 15,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 6),
                Text(
                  '${timeFormat.format(event.startTime)} – ${timeFormat.format(event.endTime)}',
                  style: TextStyle(fontSize: 13, color: AppColors.greyDark),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // ── Venue ID ────────────────────────────────
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 15,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Venue: ${event.venueId ?? 'No venue assigned'}',
                    style: TextStyle(fontSize: 13, color: AppColors.greyDark),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // ── Conflict Badge ──────────────────────────
            ConflictBadge(
              hasConflict: eventWithConflict.hasConflict,
              message: eventWithConflict.conflictMessage,
              isBufferConflict: eventWithConflict.isBufferConflict,
            ),

            const SizedBox(height: 16),

            // ── Action Buttons ──────────────────────────
            Row(
              children: [
                // Approve
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isLoading ? null : onApprove,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: const Text(
                      'Approve',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                // Reject
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isLoading ? null : onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(
                        color: AppColors.danger.withValues(alpha: 0.4),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text(
                      'Reject',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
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
