/// Pending Event Card for the FR 3.2 Event Approval Queue.
///
/// Design: Refined Enterprise Slate
///   - Amber left accent strip signals "awaiting decision"
///   - Clear typographic hierarchy: title → club → metadata
///   - Inline conflict warning when the venue is already booked
///   - Approve / Reject actions always visible at card bottom
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../edge/venue_engine/event_with_conflict.dart';

// ── Design tokens (Refined Enterprise Slate) ─────────────────────────────────
const _kAccentPending = Color(0xFFF59E0B); // amber-400
const _kChipBg = Color(0xFFFEF3C7); // amber-50
const _kChipFg = Color(0xFFB45309); // amber-700
const _kConflictBg = Color(0xFFFEF2F2); // red-50
const _kConflictBorder = Color(0xFFFCA5A5); // red-300
const _kConflictFg = Color(0xFFB91C1C); // red-700
const _kConflictIcon = Color(0xFFEF4444); // red-500
const _kMeta = Color(0xFF64748B); // slate-500
const _kDivider = Color(0xFFE2E8F0); // slate-200
const _kCardBg = Color(0xFFFFFFFF);
const _kTitle = Color(0xFF0F172A); // slate-900
const _kClubFg = Color(0xFF4F46E5); // indigo-600
const _kApprove = Color(0xFF16A34A); // green-600
const _kReject = Color(0xFFDC2626); // red-600
// Conflict-risk tokens (pending-vs-pending): amber tint, distinct from
// the red-tinted pending-vs-approved conflict banner.
const _kRiskBorder = Color(0xFFF59E0B); // amber-400
const _kRiskBg = Color(0xFFFFFBEB); // amber-50
const _kRiskPillBg = Color(0xFFFEF3C7); // amber-100
const _kRiskPillFg = Color(0xFF92400E); // amber-800
// ─────────────────────────────────────────────────────────────────────────────

/// Card representing a single pending event in the approval queue.
///
/// Accepts an [EventWithConflict] so the card simultaneously displays event
/// metadata and the result of conflict detection — no additional lookups.
///
/// When [isConflictRisk] is true the card renders with an amber border and
/// a "Conflict Risk" pill, signalling that approving this event will trigger
/// the auto-denial engine to reject another pending event for the same slot.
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

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        // Amber tint background + amber border when this card is a conflict risk.
        color: isRisk ? _kRiskBg : _kCardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isRisk ? _kRiskBorder : _kDivider,
          width: isRisk ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isRisk
                ? _kRiskBorder.withValues(alpha: 0.18)
                : const Color(0x0A000000),
            blurRadius: isRisk ? 12 : 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Accent strip: amber for risk, same amber for normal ──
              Container(width: 4, color: _kAccentPending),

              // ── Card body ────────────────────────────────────
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Header(event: event, isConflictRisk: isRisk),
                      const SizedBox(height: 14),
                      const Divider(height: 1, color: _kDivider),
                      const SizedBox(height: 14),
                      _MetaRow(event: event),
                      if (event.description != null &&
                          event.description!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _Description(
                          text: event.description!,
                          expanded: _descExpanded,
                          onToggle: () =>
                              setState(() => _descExpanded = !_descExpanded),
                        ),
                      ],
                      if (hasConflict) ...[
                        const SizedBox(height: 12),
                        _ConflictBanner(
                          message: widget.eventWithConflict.conflictMessage,
                          isBuffer:
                              widget.eventWithConflict.isBufferConflict,
                        ),
                      ],
                      const SizedBox(height: 16),
                      _ActionRow(
                        isLoading: widget.isLoading,
                        hasConflict: hasConflict,
                        onApprove: widget.onApprove,
                        onReject: widget.onReject,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                event.title as String,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _kTitle,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Conflict-risk pill (shown instead of / alongside PENDING chip)
            if (isConflictRisk)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _kRiskPillBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _kRiskBorder.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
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
              // "PENDING REVIEW" chip
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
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
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.account_balance_outlined,
                size: 14,
                color: _kClubFg,
              ),
              const SizedBox(width: 5),
              Text(
                event.clubName as String,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _kClubFg,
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
    final dateStr =
        DateFormat('EEE, d MMM yyyy').format(event.startTime as DateTime);
    final timeStr =
        '${DateFormat('hh:mm a').format(event.startTime as DateTime)}'
        ' - '
        '${DateFormat('hh:mm a').format(event.endTime as DateTime)}';

    return Wrap(
      spacing: 18,
      runSpacing: 8,
      children: [
        _MetaChip(
          icon: Icons.calendar_today_rounded,
          label: dateStr,
        ),
        _MetaChip(
          icon: Icons.schedule_rounded,
          label: timeStr,
        ),
        _MetaChip(
          icon: Icons.location_on_outlined,
          label: (event.venueId as String?) ?? 'No venue assigned',
        ),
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: _kMeta),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: _kMeta,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          maxLines: expanded ? null : 2,
          overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.black.withValues(alpha: 0.7),
            height: 1.55,
          ),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onToggle,
          child: Text(
            expanded ? 'Show less' : 'Show more',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _kClubFg,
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _kConflictBg,
        borderRadius: BorderRadius.circular(10),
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
                size: 16,
              ),
              const SizedBox(width: 6),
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
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFFBBF24)),
                  ),
                  child: const Text(
                    '15 MIN BUFFER',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFB45309),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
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
      children: [
        // Approve button
        Expanded(
          child: FilledButton.icon(
            onPressed: isLoading ? null : onApprove,
            style: FilledButton.styleFrom(
              backgroundColor: _kApprove,
              foregroundColor: AppColors.white,
              disabledBackgroundColor: _kApprove.withValues(alpha: 0.4),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: isLoading
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  )
                : const Icon(Icons.check_rounded, size: 17),
            label: const Text('Approve'),
          ),
        ),
        const SizedBox(width: 10),
        // Reject button
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isLoading ? null : onReject,
            style: OutlinedButton.styleFrom(
              foregroundColor: _kReject,
              side: BorderSide(
                color: isLoading
                    ? _kReject.withValues(alpha: 0.25)
                    : _kReject.withValues(alpha: 0.55),
              ),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(Icons.close_rounded, size: 17),
            label: const Text('Reject'),
          ),
        ),
      ],
    );
  }
}
