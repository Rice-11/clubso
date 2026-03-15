/// Schedule Conflict Engine for CLUBSO.
///
/// Tier 2 Logic — Pure Dart, on-device computation.
/// Checks whether registering for a new event would create a time overlap
/// with any of the student's existing active event registrations.
///
/// Overlap condition (standard interval test):
///   A overlaps B  iff  A.start < B.end  &&  A.end > B.start
///
/// Only [RegistrationStatus.registered] and [RegistrationStatus.waitlisted]
/// are treated as "active" — cancelled / attended entries are ignored.
library;

import '../../features/mobile/event/models/event_model.dart';
import '../../features/mobile/event/models/event_registration_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Result
// ─────────────────────────────────────────────────────────────────────────────

/// Result returned by [ScheduleEngine.checkConflict].
class ScheduleConflictResult {
  const ScheduleConflictResult._({
    required this.hasConflict,
    this.conflictingRegistration,
  });

  /// Whether a time conflict was detected.
  final bool hasConflict;

  /// The first active registration that overlaps with the requested event.
  /// Always non-null when [hasConflict] is true.
  final EventRegistrationModel? conflictingRegistration;

  factory ScheduleConflictResult.noConflict() =>
      const ScheduleConflictResult._(hasConflict: false);

  factory ScheduleConflictResult.conflict(
    EventRegistrationModel conflicting,
  ) => ScheduleConflictResult._(
        hasConflict: true,
        conflictingRegistration: conflicting,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Engine
// ─────────────────────────────────────────────────────────────────────────────

/// Detects student scheduling conflicts before event registration.
///
/// Usage:
/// ```dart
/// final result = ScheduleEngine.checkConflict(newEvent, myRegistrations);
/// if (result.hasConflict) {
///   // Show conflict sheet — result.conflictingRegistration holds the details
/// }
/// ```
class ScheduleEngine {
  /// Checks if [newEvent]'s time window overlaps with any active registration
  /// in [existingRegistrations].
  ///
  /// Returns the first conflict found, or [ScheduleConflictResult.noConflict].
  /// Fail-open: registrations with missing time data are skipped (don't block).
  static ScheduleConflictResult checkConflict(
    EventModel newEvent,
    List<EventRegistrationModel> existingRegistrations,
  ) {
    for (final reg in existingRegistrations) {
      if (!reg.status.isActive) continue; // skip cancelled / attended
      if (reg.eventId == newEvent.id) continue; // same event, ignore

      final start = reg.eventStartTime;
      final end = reg.eventEndTime;
      if (start == null || end == null) continue; // fail-open on missing data

      // Standard interval overlap: A.start < B.end && A.end > B.start
      if (newEvent.startTime.isBefore(end) && newEvent.endTime.isAfter(start)) {
        return ScheduleConflictResult.conflict(reg);
      }
    }

    return ScheduleConflictResult.noConflict();
  }
}
