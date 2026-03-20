/// Venue Conflict Engine for CLUBSO.
///
/// Tier 2 Logic - Pure Dart, capable of offline processing.
/// Implements O(n log n) conflict detection with 15-minute buffer.
/// Also flags events proposed in venues under maintenance lockdown.
library;

import '../../core/models/event_model.dart';

/// Result of a conflict check operation.
class ConflictResult {
  /// Whether there is a scheduling conflict.
  final bool isConflicting;

  /// Descriptive message about the conflict (or success).
  final String message;

  ConflictResult({required this.isConflicting, required this.message});

  /// Factory for no conflict detected.
  factory ConflictResult.noConflict() {
    return ConflictResult(
      isConflicting: false,
      message: 'No conflicts detected.',
    );
  }

  /// Factory for a scheduling conflict detected.
  factory ConflictResult.conflict(String conflictMessage) {
    return ConflictResult(isConflicting: true, message: conflictMessage);
  }

  /// Factory for a venue under maintenance lockdown.
  ///
  /// Produces a message prefixed with [_kLockedPrefix] so that
  /// [EventWithConflict.isVenueLocked] can identify this state without
  /// parsing the full message string.
  factory ConflictResult.venueLocked(String venueName) {
    return ConflictResult(
      isConflicting: true,
      message:
          '$_kLockedPrefix Requested Venue is under Maintenance/Lockdown. '
          '"$venueName" is currently offline and unavailable for bookings.',
    );
  }

  /// Sentinel prefix used by [EventWithConflict.isVenueLocked].
  static const String _kLockedPrefix = 'VENUE_LOCKED:';
}

/// Static class for venue conflict detection.
///
/// Algorithm: O(n log n) for sorting + O(n) for conflict checking.
/// - Checks venue lockdown status first (highest-priority flag).
/// - Filters out cancelled/rejected events.
/// - Sorts events by start time.
/// - Applies 15-minute buffer rule between events.
///
/// Usage:
/// ```dart
/// final result = ConflictEngine.checkConflict(
///   newEvent, existingEvents,
///   lockedVenueIds: {'abc-123'},
///   venueNames: {'abc-123': 'Tutorial Room A101 · Block A'},
/// );
/// ```
class ConflictEngine {
  /// 15-minute buffer in minutes.
  static const int bufferMinutes = 15;

  /// Check if a requested event conflicts with existing events or lockdown.
  ///
  /// [lockedVenueIds] — set of venue IDs currently under maintenance.
  /// Lockdown is checked first; if the venue is locked, a
  /// [ConflictResult.venueLocked] is returned immediately without running
  /// the scheduling overlap check.
  ///
  /// [venueNames] — optional venueId → displayName map for readable messages.
  static ConflictResult checkConflict(
    EventModel requested,
    List<EventModel> existingEvents, {
    Set<String> lockedVenueIds = const {},
    Map<String, String> venueNames = const {},
  }) {
    // No venue assigned → no venue-based conflict possible.
    if (requested.venueId == null) {
      return ConflictResult.noConflict();
    }

    // ── Priority 1: venue under maintenance lockdown ───────────────────────
    if (lockedVenueIds.contains(requested.venueId)) {
      final venueName =
          venueNames[requested.venueId!] ?? requested.venueId!;
      return ConflictResult.venueLocked(venueName);
    }

    // ── Priority 2: scheduling overlap ────────────────────────────────────
    final activeEventsInVenue = existingEvents
        .where(
          (event) =>
              event.isActive &&
              event.venueId != null &&
              event.venueId == requested.venueId &&
              event.id != requested.id,
        )
        .toList();

    if (activeEventsInVenue.isEmpty) {
      return ConflictResult.noConflict();
    }

    // Sort by start time — O(n log n)
    activeEventsInVenue.sort((a, b) => a.startTime.compareTo(b.startTime));

    // Check conflicts — O(n)
    for (final existing in activeEventsInVenue) {
      final bufferEndTime = existing.endTime.add(
        Duration(minutes: bufferMinutes),
      );

      if (requested.startTime.isBefore(bufferEndTime) &&
          requested.endTime.isAfter(existing.startTime)) {
        if (requested.startTime.isBefore(existing.endTime)) {
          return ConflictResult.conflict(
            "Conflict: '${existing.title}' is scheduled from "
            "${_formatTime(existing.startTime)} to ${_formatTime(existing.endTime)}. "
            "Events cannot overlap.",
          );
        } else {
          return ConflictResult.conflict(
            "Conflict: '${existing.title}' ends at ${_formatTime(existing.endTime)}. "
            "A $bufferMinutes-minute buffer is required. "
            "Next event can start at ${_formatTime(bufferEndTime)} or later.",
          );
        }
      }
    }

    return ConflictResult.noConflict();
  }

  /// Helper to format DateTime to readable HH:mm string.
  static String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
