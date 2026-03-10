/// Event management providers for the Admin Event Queue.
///
/// Tier 3 Data + Tier 2 Logic integration via Riverpod.
/// Fetches pending/approved events and runs them through the ConflictEngine.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/models/event_model.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../edge/venue_engine/event_with_conflict.dart';
import '../../../../edge/venue_engine/venue_engine.dart';

// ============================================================
// Tier 3 — Raw Data Providers
// ============================================================

/// Fetches all events with status = 'pending'.
final pendingEventsProvider = FutureProvider<List<EventModel>>((ref) async {
  final response = await SupabaseService.from(Tables.event)
      .select()
      .eq('status', 'pending_approval')
      .order('start_time', ascending: true);

  return (response as List).map((json) => EventModel.fromJson(json)).toList();
});

/// Fetches all events with status = 'approved'.
final approvedEventsProvider = FutureProvider<List<EventModel>>((ref) async {
  final response = await SupabaseService.from(
    Tables.event,
  ).select().eq('status', 'approved').order('start_time', ascending: true);

  return (response as List).map((json) => EventModel.fromJson(json)).toList();
});

// ============================================================
// Tier 2 — Conflict-Enriched Provider
// ============================================================

/// Fetches pending events and runs each through the [ConflictEngine] against
/// all approved events.
///
/// Returns [List<EventWithConflict>] so the UI can display conflict badges
/// without knowing how conflicts are calculated.
final pendingEventsWithConflictsProvider =
    FutureProvider<List<EventWithConflict>>((ref) async {
      // Wait for both data sets
      final pending = await ref.watch(pendingEventsProvider.future);
      final approved = await ref.watch(approvedEventsProvider.future);

      // Run each pending event through the engine (pure Dart, no I/O)
      return pending.map((event) {
        final result = ConflictEngine.checkConflict(event, approved);
        return EventWithConflict(event: event, conflictResult: result);
      }).toList();
    });

// ============================================================
// Mutations
// ============================================================

/// Updates an event's status in Supabase and invalidates cached providers.
///
/// Usage:
/// ```dart
/// await ref.read(updateEventStatusProvider)(eventId, 'approved');
/// ```
final updateEventStatusProvider =
    Provider<Future<void> Function(String eventId, String newStatus)>((ref) {
      return (String eventId, String newStatus) async {
        await SupabaseService.from(
          Tables.event,
        ).update({'status': newStatus}).eq('id', eventId);

        // Invalidate to trigger a fresh fetch
        ref.invalidate(pendingEventsProvider);
        ref.invalidate(approvedEventsProvider);
        ref.invalidate(pendingEventsWithConflictsProvider);
      };
    });
