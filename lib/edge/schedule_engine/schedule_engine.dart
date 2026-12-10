/// Checks if a new event overlaps with a student's existing events or classes.
/// Only active or waitlisted registrations count as conflicts, and entries with missing times are skipped.
library;

import '../../features/mobile/event/models/event_model.dart';
import '../../features/mobile/event/models/event_registration_model.dart';
import '../../features/mobile/timetable/models/timetable_entry_model.dart';

class ScheduleConflictResult {
  const ScheduleConflictResult._({
    required this.hasConflict,
    this.conflictingRegistration,
    this.conflictingClass,
  });

  final bool hasConflict;
  final EventRegistrationModel? conflictingRegistration;
  final TimetableEntry? conflictingClass;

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

class ScheduleEngine {
  /// Checks event clashes first, then class timetable clashes (which only warn the student).
  /// Skips entries with missing or unreadable times instead of blocking registration.
  static ScheduleConflictResult checkConflict(
    EventModel newEvent,
    List<EventRegistrationModel> existingRegistrations, {
    List<TimetableEntry> timetableEntries = const [],
  }) {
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

  /// Turns a date like '2026-03-16' and a 12-hour time like '9:00 AM' into a DateTime, or null if unreadable.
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
