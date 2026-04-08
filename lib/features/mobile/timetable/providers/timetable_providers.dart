library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/timetable_entry_model.dart';
import '../repositories/timetable_repository.dart';

// ── State ──────────────────────────────────────────────────────────────────

class TimetableState {
  const TimetableState({
    this.isLoading = false,
    this.entries = const [],
    this.semester,
    this.lastSync,
    this.errorMessage,
  });

  final bool isLoading;
  final List<TimetableEntry> entries;
  final String? semester;
  final DateTime? lastSync;
  final String? errorMessage;

  bool get hasData => entries.isNotEmpty;

  /// Formats "202501 Semester 1" → "Year 2025 · Sem 1". Falls back to raw.
  String get formattedSemester {
    if (semester == null || semester!.isEmpty) return '';
    final m = RegExp(r'(\d{4})\d{2}\s+Semester\s+(\d+)', caseSensitive: false)
        .firstMatch(semester!);
    if (m != null) return 'Year ${m.group(1)} · Sem ${m.group(2)}';
    return semester!;
  }

  /// The date of the last known class entry — approximates semester end.
  DateTime? get semesterEndDate {
    DateTime? latest;
    for (final e in entries) {
      try {
        final d = DateTime.parse(e.date);
        if (latest == null || d.isAfter(latest)) latest = d;
      } catch (_) {}
    }
    return latest;
  }

  /// True when today is past the last known class day.
  bool get isSemesterEnded {
    final end = semesterEndDate;
    if (end == null) return false;
    final endOfDay = DateTime(end.year, end.month, end.day, 23, 59, 59);
    return DateTime.now().isAfter(endOfDay);
  }

  /// Parses entry week labels (e.g. "Week 8 : 2026-03-16 – 2026-03-22") to
  /// find the week number that contains [date]. Returns null if not covered.
  int? weekNumberFor(DateTime date) {
    final target = DateTime(date.year, date.month, date.day);
    final re = RegExp(
      r'Week\s+(\d+)\s*[:\-]\s*(\d{4}-\d{2}-\d{2})\s*[–\-]\s*(\d{4}-\d{2}-\d{2})',
    );
    for (final e in entries) {
      final m = re.firstMatch(e.week);
      if (m == null) continue;
      final n = int.tryParse(m.group(1)!);
      final s = DateTime.tryParse(m.group(2)!);
      final end = DateTime.tryParse(m.group(3)!);
      if (n == null || s == null || end == null) continue;
      final ws = DateTime(s.year, s.month, s.day);
      final we = DateTime(end.year, end.month, end.day);
      if (!target.isBefore(ws) && !target.isAfter(we)) return n;
    }
    return null;
  }

  /// Computes the academic week number for [date] by counting 7-day blocks
  /// from the first week's start. Used as a fallback when [weekNumberFor]
  /// cannot match the exact week-label format.
  int? weekIndexFor(DateTime date) {
    final first = firstWeekStart;
    if (first == null) return null;
    final target = DateTime(date.year, date.month, date.day);
    final firstDay = DateTime(first.year, first.month, first.day);
    final diff = target.difference(firstDay).inDays;
    if (diff < 0) return null;
    final week = (diff ~/ 7) + 1;
    final total = totalWeeks;
    return (total > 0 && week > total) ? null : week;
  }

  /// The Monday of Week 1 — the earliest valid navigation boundary.
  DateTime? get firstWeekStart {
    final re = RegExp(r'Week\s+1\s*[:\-]\s*(\d{4}-\d{2}-\d{2})');
    for (final e in entries) {
      final m = re.firstMatch(e.week);
      if (m != null) return DateTime.tryParse(m.group(1)!);
    }
    return null;
  }

  /// The Monday of the last week — the latest valid navigation boundary.
  DateTime? get lastWeekStart {
    final total = totalWeeks;
    if (total == 0) return null;
    final re = RegExp('Week\\s+$total\\s*[:\\-]\\s*(\\d{4}-\\d{2}-\\d{2})');
    for (final e in entries) {
      final m = re.firstMatch(e.week);
      if (m != null) return DateTime.tryParse(m.group(1)!);
    }
    return null;
  }

  /// Maximum week number present in loaded entries (typically 14).
  int get totalWeeks {
    var max = 0;
    final re = RegExp(r'Week\s+(\d+)');
    for (final e in entries) {
      final m = re.firstMatch(e.week);
      if (m == null) continue;
      final n = int.tryParse(m.group(1)!) ?? 0;
      if (n > max) max = n;
    }
    return max;
  }

  TimetableState copyWith({
    bool? isLoading,
    List<TimetableEntry>? entries,
    String? semester,
    DateTime? lastSync,
    bool clearError = false,
    String? errorMessage,
  }) => TimetableState(
    isLoading: isLoading ?? this.isLoading,
    entries: entries ?? this.entries,
    semester: semester ?? this.semester,
    lastSync: lastSync ?? this.lastSync,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
  );
}

// ── Notifier ───────────────────────────────────────────────────────────────

class TimetableNotifier extends Notifier<TimetableState> {
  final _repo = TimetableRepository();

  @override
  TimetableState build() {
    _load();
    return const TimetableState(isLoading: true);
  }

  Future<void> _load() async {
    final entries = await _repo.load();
    final semester = await _repo.getSemester();
    final lastSync = await _repo.getLastSync();
    state = state.copyWith(
      isLoading: false,
      entries: entries,
      semester: semester,
      lastSync: lastSync,
    );
  }

  Future<void> importEntries(
    List<TimetableEntry> entries,
    String semester,
  ) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.save(entries, semester);
      final lastSync = await _repo.getLastSync();
      state = state.copyWith(
        isLoading: false,
        entries: entries,
        semester: semester,
        lastSync: lastSync,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to save timetable: $e',
      );
    }
  }

  Future<void> clear() async {
    await _repo.clear();
    state = const TimetableState();
  }

  List<TimetableEntry> entriesForDate(DateTime date) =>
      _repo.filterForDate(state.entries, date);

  /// Returns true when the semester has ended AND the advance hasn't run yet.
  Future<bool> shouldAdvanceSemester() async {
    if (!state.isSemesterEnded) return false;
    final sem = state.semester;
    if (sem == null || sem.isEmpty) return false;
    return !(await _repo.hasSemesterBeenAdvanced(sem));
  }

  /// Marks the current semester's advance as done so it doesn't repeat.
  Future<void> markSemesterAdvanced() async {
    final sem = state.semester;
    if (sem == null || sem.isEmpty) return;
    await _repo.markSemesterAdvanced(sem);
  }
}

final timetableProvider =
    NotifierProvider<TimetableNotifier, TimetableState>(TimetableNotifier.new);

/// Emits at subscription time and again at each local day rollover.
final timetableDateTickerProvider = StreamProvider.autoDispose<DateTime>((
  ref,
) async* {
  while (true) {
    final now = DateTime.now();
    yield now;
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    await Future<void>.delayed(nextDay.difference(now));
  }
});
