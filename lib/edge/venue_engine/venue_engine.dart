/// Checks if an event can book a venue, enforcing maintenance locks and a 15-minute gap between events.
library;

import '../../core/models/event_model.dart';

class ConflictResult {
  final bool isConflicting;
  final String message;

  ConflictResult({required this.isConflicting, required this.message});

  factory ConflictResult.noConflict() {
    return ConflictResult(
      isConflicting: false,
      message: 'No conflicts detected.',
    );
  }

  factory ConflictResult.conflict(String conflictMessage) {
    return ConflictResult(isConflicting: true, message: conflictMessage);
  }

  /// Marks a maintenance-lock conflict with a prefix so the UI can detect it easily.
  factory ConflictResult.venueLocked(String venueName) {
    return ConflictResult(
      isConflicting: true,
      message:
          '$_kLockedPrefix Requested Venue is under Maintenance/Lockdown. '
          '"$venueName" is currently offline and unavailable for bookings.',
    );
  }

  static const String _kLockedPrefix = 'VENUE_LOCKED:';
}

class ConflictEngine {
  static const int bufferMinutes = 15;

  /// Returns a conflict if the venue is locked for maintenance or if another active event overlaps (including the 15-minute gap).
  static ConflictResult checkConflict(
    EventModel requested,
    List<EventModel> existingEvents, {
    Set<String> lockedVenueIds = const {},
    Map<String, String> venueNames = const {},
  }) {
    if (requested.venueId == null) {
      return ConflictResult.noConflict();
    }

    if (lockedVenueIds.contains(requested.venueId)) {
      final venueName =
          venueNames[requested.venueId!] ?? requested.venueId!;
      return ConflictResult.venueLocked(venueName);
    }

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

    activeEventsInVenue.sort((a, b) => a.startTime.compareTo(b.startTime));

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

  static String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
