/// Pending Event Card for the FR 3.2 Event Approval Queue.
///
/// Design: Enterprise Light — integrates with the dashboard's light theme.
///   - Clear typographic hierarchy: title → club → metadata
///   - Inline conflict warning when the venue is already booked
///   - Compact Approve / Reject actions aligned to the right
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../edge/venue_engine/event_with_conflict.dart';

// ── Semantic design tokens (conflict & risk — independent of light/dark theme) ─
const _kChipBg = Color(0x33F59E0B); // amber tint — "PENDING REVIEW" chip bg
const _kChipFg = Color(0xFFFBBF24); // amber-300 — "PENDING REVIEW" chip label
const _kConflictBg = Color(0x18EF4444); // red-500@10% — conflict banner bg
const _kConflictBorder = Color(0x40EF4444); // red-500@25% — conflict border
const _kConflictFg = Color(
  0xFFDC2626,
); // red-600 — conflict text (readable on light)
const _kConflictIcon = Color(0xFFEF4444); // red-500 — conflict icon
// Conflict-risk tokens (pending-vs-pending venue competition)
const _kRiskBorder = Color(0xFFF59E0B); // amber-400 — risk card border
const _kRiskBg = Color(0x12F59E0B); // amber-500@7% — risk card background
const _kRiskPillBg = Color(0x33F59E0B); // amber pill background
const _kRiskPillFg = Color(0xFFFBBF24); // amber-300 — risk pill label
// ─────────────────────────────────────────────────────────────────────────────

/// Card representing a single pending event in the approval queue.
///
/// Accepts an [EventWithConflict] so the card simultaneously displays event
/// metadata and the result of conflict detection — no additional lookups.
class PendingEventCard extends StatefulWidget {
  final EventWithConflict eventWithConflict;

  /// Called when the admin taps Approve.
  final VoidCallback? onApprove;

  /// Called when the admin taps Reject (the screen owns the reason dialog).
  final VoidCallback? onReject;

  /// Disables both action buttons while an async operation is in flight.
  final bool isLoading;

  /// When true this event competes with another pending event for the same
  /// venue + time slot. Renders an amber warning border.
  final bool isConflictRisk;

  const PendingEventCard({
    super.key,
    required this.eventWithConflict,
    this.onApprove,
    this.onReject,
    this.isLoading = false,
    this.isConflictRisk = false,
  });

  @override
  State<PendingEventCard> createState() => _PendingEventCardState();
}

class _PendingEventCardState extends State<PendingEventCard> {
  bool _descExpanded = false;

  @override
  Widget build(BuildContext context) {
    final event = widget.eventWithConflict.event;
    final hasConflict = widget.eventWithConflict.hasConflict;
    final isRisk = widget.isConflictRisk;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: isRisk ? _kRiskBg : colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isRisk ? _kRiskBorder : colorScheme.outlineVariant,
          width: isRisk ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header: title + chips ────────────────
            _Header(event: event, isConflictRisk: isRisk),
            const SizedBox(height: 10),
            Divider(height: 1, color: colorScheme.outlineVariant),
            const SizedBox(height: 10),

            // ── Metadata + description ───────────────
            _MetaRow(event: event),
            if (event.description != null && event.description!.isNotEmpty) ...[
              const SizedBox(height: 10),
              _Description(
                text: event.description!,
                expanded: _descExpanded,
                onToggle: () => setState(() => _descExpanded = !_descExpanded),
              ),
            ],

            // ── Conflict banner ──────────────────────
            if (hasConflict) ...[
              const SizedBox(height: 10),
              _ConflictBanner(
                message: widget.eventWithConflict.conflictMessage,
                isBuffer: widget.eventWithConflict.isBufferConflict,
              ),
            ],

            const SizedBox(height: 14),

            // ── Action row ───────────────────────────
            _ActionRow(
              isLoading: widget.isLoading,
              hasConflict: hasConflict,
              onApprove: widget.onApprove,
              onReject: widget.onReject,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Header: title + club name + status chip ───────────────────────────────────

class _Header extends StatelessWidget {
  final dynamic event; // EventModel
  final bool isConflictRisk;

  const _Header({required this.event, this.isConflictRisk = false});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                event.title as String,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Conflict-risk pill OR pending chip
            if (isConflictRisk)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _kRiskPillBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _kRiskBorder.withValues(alpha: 0.5),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 11,
                      color: _kRiskPillFg,
                    ),
                    SizedBox(width: 3),
                    Text(
                      'CONFLICT RISK',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: _kRiskPillFg,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _kChipBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'PENDING REVIEW',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _kChipFg,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
          ],
        ),
        if (event.clubName != null) ...[
          const SizedBox(height: 5),
          Row(
            children: [
              Icon(
                Icons.account_balance_outlined,
                size: 13,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 5),
              Text(
                event.clubName as String,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ── Meta row: date · time range · venue ───────────────────────────────────────

class _MetaRow extends StatelessWidget {
  final dynamic event; // EventModel

  const _MetaRow({required this.event});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat(
      'EEE, d MMM yyyy',
    ).format(event.startTime as DateTime);
    final timeStr =
        '${DateFormat('hh:mm a').format(event.startTime as DateTime)}'
        ' – '
        '${DateFormat('hh:mm a').format(event.endTime as DateTime)}';

    final venueName = (event.venueName as String?)?.trim();
    final venueId = (event.venueId as String?)?.trim();
    final venueLabel = venueName != null && venueName.isNotEmpty
        ? venueName
        : venueId != null && venueId.isNotEmpty
        ? 'Venue assigned'
        : 'No venue assigned';

    return Wrap(
      spacing: 20,
      runSpacing: 6,
      children: [
        _MetaChip(icon: Icons.calendar_today_rounded, label: dateStr),
        _MetaChip(icon: Icons.schedule_rounded, label: timeStr),
        _MetaChip(icon: Icons.location_on_outlined, label: venueLabel),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final metaColor = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.55);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: metaColor),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: metaColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ── Collapsible description ───────────────────────────────────────────────────

class _Description extends StatelessWidget {
  final String text;
  final bool expanded;
  final VoidCallback onToggle;

  const _Description({
    required this.text,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          maxLines: expanded ? null : 2,
          overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            color: colorScheme.onSurface.withValues(alpha: 0.8),
            height: 1.55,
          ),
        ),
        const SizedBox(height: 2),
        GestureDetector(
          onTap: onToggle,
          child: Text(
            expanded ? 'Show less' : 'Show more',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Conflict warning banner ───────────────────────────────────────────────────

class _ConflictBanner extends StatelessWidget {
  final String message;
  final bool isBuffer;

  const _ConflictBanner({required this.message, required this.isBuffer});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _kConflictBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kConflictBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: _kConflictIcon,
                size: 14,
              ),
              const SizedBox(width: 5),
              const Text(
                'VENUE CONFLICT',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: _kConflictFg,
                  letterSpacing: 0.8,
                ),
              ),
              if (isBuffer) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Text(
                    '15 MIN BUFFER',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: AppColors.warning,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            message,
            style: const TextStyle(
              fontSize: 12,
              color: _kConflictFg,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Action buttons ────────────────────────────────────────────────────────────

class _ActionRow extends StatelessWidget {
  final bool isLoading;
  final bool hasConflict;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  const _ActionRow({
    required this.isLoading,
    required this.hasConflict,
    this.onApprove,
    this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // Reject — outlined, danger colour
        OutlinedButton.icon(
          onPressed: isLoading ? null : onReject,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.danger,
            side: BorderSide(
              color: isLoading
                  ? AppColors.danger.withValues(alpha: 0.25)
                  : AppColors.danger.withValues(alpha: 0.5),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          icon: const Icon(Icons.close_rounded, size: 15),
          label: const Text('Reject'),
        ),
        const SizedBox(width: 8),
        // Approve — filled, success colour (primary CTA)
        FilledButton.icon(
          onPressed: isLoading ? null : onApprove,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.success,
            foregroundColor: AppColors.white,
            disabledBackgroundColor: AppColors.success.withValues(alpha: 0.4),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          icon: isLoading
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.white,
                  ),
                )
              : const Icon(Icons.check_rounded, size: 15),
          label: const Text('Approve'),
        ),
      ],
    );
  }
}
