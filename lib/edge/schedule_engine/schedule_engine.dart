/// Schedule Conflict Engine for CLUBSO.
///
/// Tier 2 Logic — Pure Dart, on-device computation.
/// Checks whether registering for a new event would create a time overlap
/// with any of the student's existing active event registrations, or with
/// a class from their imported timetable.
///
/// Overlap condition (standard interval test):
///   A overlaps B  iff  A.start < B.end  &&  A.end > B.start
///
/// Only [RegistrationStatus.registered] and [RegistrationStatus.waitlisted]
/// are treated as "active" — cancelled / attended entries are ignored.
library;

import '../../features/mobile/event/models/event_model.dart';
import '../../features/mobile/event/models/event_registration_model.dart';
import '../../features/mobile/timetable/models/timetable_entry_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Result
// ─────────────────────────────────────────────────────────────────────────────

/// Result returned by [ScheduleEngine.checkConflict].
class ScheduleConflictResult {
  const ScheduleConflictResult._({
    required this.hasConflict,
    this.conflictingRegistration,
    this.conflictingClass,
  });

  /// Whether a time conflict was detected.
  final bool hasConflict;

  /// Set when the conflict is with another registered club event.
  final EventRegistrationModel? conflictingRegistration;

  /// Set when the conflict is with a class from the student's timetable.
  final TimetableEntry? conflictingClass;

  /// True when the conflict is a class clash (not a club-event clash).
  bool get isClassConflict => conflictingClass != null;

  factory ScheduleConflictResult.noConflict() =>
      const ScheduleConflictResult._(hasConflict: false);

  factory ScheduleConflictResult.conflict(
    EventRegistrationModel conflicting,
  ) => ScheduleConflictResult._(
        hasConflict: true,
        conflictingRegistration: conflicting,
      );

  factory ScheduleConflictResult.classConflict(TimetableEntry entry) =>
      ScheduleConflictResult._(hasConflict: true, conflictingClass: entry);
}

// ─────────────────────────────────────────────────────────────────────────────
// Engine
// ─────────────────────────────────────────────────────────────────────────────

/// Detects student scheduling conflicts before event registration.
///
/// Usage:
/// ```dart
/// final result = ScheduleEngine.checkConflict(
///   newEvent,
///   myRegistrations,
///   timetableEntries: timetable,
/// );
/// if (result.hasConflict) {
///   if (result.isClassConflict) {
///     // Warn about class clash — user can still register
///   } else {
///     // Offer to cancel the conflicting registration
///   }
/// }
/// ```
class ScheduleEngine {
  /// Checks if [newEvent]'s time window overlaps with any active registration
  /// in [existingRegistrations], or with any class in [timetableEntries].
  ///
  /// Event-vs-event conflicts are checked first. Class conflicts are checked
  /// second — they are soft warnings (user may still choose to register).
  ///
  /// Returns the first conflict found, or [ScheduleConflictResult.noConflict].
  /// Fail-open: entries with missing / unparseable time data are skipped.
  static ScheduleConflictResult checkConflict(
    EventModel newEvent,
    List<EventRegistrationModel> existingRegistrations, {
    List<TimetableEntry> timetableEntries = const [],
  }) {
    // ── 1. Club-event conflicts ───────────────────────────────────────────
    for (final reg in existingRegistrations) {
      if (!reg.status.isActive) continue;
      if (reg.eventId == newEvent.id) continue;

      final start = reg.eventStartTime;
      final end = reg.eventEndTime;
      if (start == null || end == null) continue;

      if (newEvent.startTime.isBefore(end) && newEvent.endTime.isAfter(start)) {
        return ScheduleConflictResult.conflict(reg);
      }
    }

    // ── 2. Timetable (class) conflicts ────────────────────────────────────
    for (final entry in timetableEntries) {
      final classStart = _parseEntryTime(entry.date, entry.startTime);
      final classEnd = _parseEntryTime(entry.date, entry.endTime);
      if (classStart == null || classEnd == null) continue;

      if (newEvent.startTime.isBefore(classEnd) &&
          newEvent.endTime.isAfter(classStart)) {
        return ScheduleConflictResult.classConflict(entry);
      }
    }

    return ScheduleConflictResult.noConflict();
  }

  /// Parses a [TimetableEntry]'s separate date + time strings into [DateTime].
  ///
  /// [date]  — ISO date string: `'2026-03-16'`
  /// [time]  — 12-hour string:  `'9:00 AM'` or `'10:00 AM'`
  ///
  /// Returns null on any parse failure (fail-open policy).
  static DateTime? _parseEntryTime(String date, String time) {
    try {
      final d = DateTime.parse(date);
      final t = time.toUpperCase().trim();
      final isPM = t.endsWith('PM');
      final numStr = t.replaceAll('AM', '').replaceAll('PM', '').trim();
      final parts = numStr.split(':');
      if (parts.length < 2) return null;
      int hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      if (isPM && hour != 12) hour += 12;
      if (!isPM && hour == 12) hour = 0;
      return DateTime(d.year, d.month, d.day, hour, minute);
    } catch (_) {
      return null;
    }
  }
}
