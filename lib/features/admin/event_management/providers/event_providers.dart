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
import '../../dashboard/providers/admin_session_provider.dart';
import '../../dashboard/providers/venue_lockdown_providers.dart';
import '../services/event_management_service.dart';

// ============================================================
// Tier 3 — Raw Data Providers
// ============================================================

/// Fetches all events with status = 'pending_approval', scoped to the
/// admin's university via the club FK (event → club.university_id).
///
/// Joins the `club` table via the `club_id` FK so [EventModel.clubName]
/// is populated with zero extra round-trips.
final pendingEventsProvider = FutureProvider<List<EventModel>>((ref) async {
  final universityId = await ref.watch(adminUniversityIdProvider.future);
  final response = await SupabaseService.from(Tables.event)
      .select('*, club!club_id(name, university_id)')
      .eq('status', 'pending_approval')
      .eq('club.university_id', universityId)
      .order('start_time', ascending: true);

  return (response as List).map((json) => EventModel.fromJson(json)).toList();
});

/// Fetches all events with status = 'approved', scoped to the admin's university.
final approvedEventsProvider = FutureProvider<List<EventModel>>((ref) async {
  final universityId = await ref.watch(adminUniversityIdProvider.future);
  final response = await SupabaseService.from(Tables.event)
      .select('*, club!club_id(university_id)')
      .eq('status', 'approved')
      .eq('club.university_id', universityId)
      .order('start_time', ascending: true);

  return (response as List).map((json) => EventModel.fromJson(json)).toList();
});

// ============================================================
// Tier 2 — Conflict-Enriched Provider
// ============================================================

/// Fetches pending events (with club name) and runs each through the
/// [ConflictEngine] against all approved events and locked venue IDs.
///
/// Returns [List<EventWithConflict>] so the UI can display conflict badges
/// without knowing how conflicts are calculated.
///
/// Lockdown check runs first: if a pending event's venue is under maintenance,
/// [EventWithConflict.isVenueLocked] will be true regardless of scheduling.
final pendingEventsWithConflictsProvider =
    FutureProvider<List<EventWithConflict>>((ref) async {
      final pending = await ref.watch(pendingEventsProvider.future);
      final approved = await ref.watch(approvedEventsProvider.future);

      // Fetch all venues to build locked-ID set and name map.
      // Watching this ensures the provider re-runs whenever a venue is
      // locked or unlocked from the Safety Center.
      final allVenues = await ref.watch(allVenuesProvider.future);
      final lockedVenueIds =
          allVenues.where((v) => !v.isAvailable).map((v) => v.id).toSet();
      final venueNames = {for (final v in allVenues) v.id: v.displayName};

      return pending.map((event) {
        final result = ConflictEngine.checkConflict(
          event,
          approved,
          lockedVenueIds: lockedVenueIds,
          venueNames: venueNames,
        );
        return EventWithConflict(event: event, conflictResult: result);
      }).toList();
    });

// ============================================================
// Tier 2 — Pending-vs-Pending Conflict Risk (for UI highlighting)
// ============================================================

/// Returns the set of pending event IDs that share a venue AND an overlapping
/// time window with at least one OTHER pending event.
///
/// This is distinct from [pendingEventsWithConflictsProvider], which checks
/// pending events against APPROVED events. This provider checks pending events
/// against each other — i.e. "if I approve one, the other will be auto-denied."
///
/// Used by [EventApprovalScreen] to render an amber warning border on
/// conflicting pairs so the admin knows approving one will auto-deny the other.
///
/// Pure Dart — no extra Supabase call. Derives from [pendingEventsProvider]
/// which is already in cache.
final pendingConflictRiskIdsProvider = Provider<Set<String>>((ref) {
  final asyncEvents = ref.watch(pendingEventsProvider);

  return asyncEvents.maybeWhen(
    data: (events) {
      final riskIds = <String>{};

      for (var i = 0; i < events.length; i++) {
        for (var j = i + 1; j < events.length; j++) {
          final a = events[i];
          final b = events[j];

          // Only flag if both have a venue assigned and it is the same venue.
          if (a.venueId == null || b.venueId == null) continue;
          if (a.venueId != b.venueId) continue;

          // Standard interval overlap: start_A < end_B AND end_A > start_B
          if (a.startTime.isBefore(b.endTime) &&
              a.endTime.isAfter(b.startTime)) {
            riskIds.add(a.id);
            riskIds.add(b.id);
          }
        }
      }

      return riskIds;
    },
    orElse: () => <String>{},
  );
});

// ============================================================
// Mutations — FR 3.2 Adjudication
// ============================================================

/// Approves a pending event and immediately invalidates all related providers
/// so the card disappears from the queue without a manual refresh.
///
/// Usage:
/// ```dart
/// await ref.read(approveEventProvider)(eventId, eventTitle: title);
/// ```
final approveEventProvider =
    Provider<Future<void> Function(String, {String? eventTitle})>((ref) {
      return (String eventId, {String? eventTitle}) async {
        await EventManagementService.instance.approveEvent(
          eventId,
          eventTitle: eventTitle,
        );
        ref.invalidate(pendingEventsProvider);
        ref.invalidate(approvedEventsProvider);
        ref.invalidate(pendingEventsWithConflictsProvider);
      };
    });

/// Rejects a pending event with a reason and immediately invalidates all
/// related providers so the card is removed from the queue.
///
/// Usage:
/// ```dart
/// await ref.read(rejectEventProvider)(eventId, reason, eventTitle: title);
/// ```
final rejectEventProvider =
    Provider<Future<void> Function(String, String, {String? eventTitle})>(
      (ref) {
        return (
          String eventId,
          String reason, {
          String? eventTitle,
        }) async {
          await EventManagementService.instance.rejectEvent(
            eventId,
            reason,
            eventTitle: eventTitle,
          );
          ref.invalidate(pendingEventsProvider);
          ref.invalidate(approvedEventsProvider);
          ref.invalidate(pendingEventsWithConflictsProvider);
        };
      },
    );

/// Cancels an approved event and immediately invalidates [approvedEventsProvider]
/// so it disappears from the Approved Events tab without a manual refresh.
///
/// Usage:
/// ```dart
/// await ref.read(cancelEventProvider)(eventId, eventTitle: title);
/// ```
final cancelEventProvider =
    Provider<Future<void> Function(String, {String? eventTitle})>((ref) {
      return (String eventId, {String? eventTitle}) async {
        await EventManagementService.instance.cancelEvent(
          eventId,
          eventTitle: eventTitle,
        );
        ref.invalidate(approvedEventsProvider);
        ref.invalidate(pendingEventsWithConflictsProvider);
      };
    });

/// Updates an event's status in Supabase and invalidates cached providers.
///
/// Kept for backward compatibility with [EventQueueScreen].
final updateEventStatusProvider =
    Provider<Future<void> Function(String eventId, String newStatus)>((ref) {
      return (String eventId, String newStatus) async {
        await SupabaseService.from(
          Tables.event,
        ).update({'status': newStatus}).eq('id', eventId);

        ref.invalidate(pendingEventsProvider);
        ref.invalidate(approvedEventsProvider);
        ref.invalidate(pendingEventsWithConflictsProvider);
      };
    });
