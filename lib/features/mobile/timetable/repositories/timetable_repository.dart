library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/timetable_entry_model.dart';

class TimetableRepository {
  static const _entriesKey = 'timetable_entries_v1';
  static const _semesterKey = 'timetable_semester_v1';
  static const _syncKey = 'timetable_sync_date_v1';

  Future<void> save(List<TimetableEntry> entries, String semester) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(entries.map((e) => e.toJson()).toList());
    await Future.wait([
      prefs.setString(_entriesKey, encoded),
      prefs.setString(_semesterKey, semester),
      prefs.setString(_syncKey, DateTime.now().toIso8601String()),
    ]);
  }

  Future<List<TimetableEntry>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_entriesKey);
    if (encoded == null) return [];
    try {
      final list = jsonDecode(encoded) as List<dynamic>;
      return list
          .map((e) => TimetableEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<String?> getSemester() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_semesterKey);
  }

  Future<DateTime?> getLastSync() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString(_syncKey);
    if (s == null) return null;
    try {
      return DateTime.parse(s);
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(_entriesKey),
      prefs.remove(_semesterKey),
      prefs.remove(_syncKey),
    ]);
  }

  // ── Semester-advance tracking ────────────────────────────────────────────

  static const _advancePrefix = 'timetable_advance_v1_';

  /// Returns true if the semester-advance has already been applied for [semester].
  Future<bool> hasSemesterBeenAdvanced(String semester) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_advancePrefix${semester.hashCode}') ?? false;
  }

  /// Records that the semester-advance has been applied for [semester].
  Future<void> markSemesterAdvanced(String semester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_advancePrefix${semester.hashCode}', true);
  }

  List<TimetableEntry> filterForDate(
    List<TimetableEntry> entries,
    DateTime date,
  ) {
    final dateStr =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    final filtered =
        entries.where((e) => e.date == dateStr).toList()
          ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    return filtered;
  }
}
