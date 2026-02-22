/// Venue Conflict Engine for CLUBSO.
///
/// Tier 2 Logic - Pure Dart, capable of offline processing.
/// Implements O(n log n) conflict detection with 15-minute buffer.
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

  /// Factory for conflict detected.
  factory ConflictResult.conflict(String conflictMessage) {
    return ConflictResult(isConflicting: true, message: conflictMessage);
  }
}

/// Static class for venue conflict detection.
///
/// Algorithm: O(n log n) for sorting + O(n) for conflict checking.
/// - Filters out cancelled/rejected events
/// - Sorts events by start time
/// - Applies 15-minute buffer rule between events
///
/// Usage:
/// ```dart
/// final result = ConflictEngine.checkConflict(newEvent, existingEvents);
/// if (result.isConflicting) {
///   showError(result.message);
/// }
/// ```
class ConflictEngine {
  /// 15-minute buffer in minutes.
  static const int bufferMinutes = 15;

  /// Check if a requested event conflicts with existing events in the same venue.
  ///
  /// Returns [ConflictResult] with conflict status and descriptive message.
  static ConflictResult checkConflict(
    EventModel requested,
    List<EventModel> existingEvents,
  ) {
    // If the requested event has no venue, no venue-based conflicts are possible
    if (requested.venueId == null) {
      return ConflictResult.noConflict();
    }

    // Filter to only active events in the same venue
    final activeEventsInVenue = existingEvents
        .where(
          (event) =>
              event.isActive &&
              event.venueId != null &&
              event.venueId == requested.venueId &&
              event.id != requested.id, // Exclude the requested event itself
        )
        .toList();

    // If no active events, no conflict
    if (activeEventsInVenue.isEmpty) {
      return ConflictResult.noConflict();
    }

    // Sort by start time for efficient checking - O(n log n)
    activeEventsInVenue.sort((a, b) => a.startTime.compareTo(b.startTime));

    // Check conflicts - O(n) in worst case
    for (final existing in activeEventsInVenue) {
      // Calculate buffer end time (existing event end + 15 minutes)
      final bufferEndTime = existing.endTime.add(
        Duration(minutes: bufferMinutes),
      );

      // Check if requested event overlaps with existing event or violates buffer
      if (requested.startTime.isBefore(bufferEndTime) &&
          requested.endTime.isAfter(existing.startTime)) {
        // Determine specific conflict message
        if (requested.startTime.isBefore(existing.endTime)) {
          // Direct overlap
          return ConflictResult.conflict(
            "Conflict: '${existing.title}' is scheduled from "
            "${_formatTime(existing.startTime)} to ${_formatTime(existing.endTime)}. "
            "Events cannot overlap.",
          );
        } else {
          // Buffer violation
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

  /// Helper to format DateTime to readable time string.
  static String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
