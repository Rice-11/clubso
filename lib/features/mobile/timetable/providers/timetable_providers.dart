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
}

final timetableProvider =
    NotifierProvider<TimetableNotifier, TimetableState>(TimetableNotifier.new);
