/// Providers for pending event approvals, conflict checks, and approve/reject/cancel actions.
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

final pendingEventsProvider = FutureProvider<List<EventModel>>((ref) async {
  final universityId = await ref.watch(adminUniversityIdProvider.future);
  final response = await SupabaseService.from(Tables.event)
      .select('*, club!club_id(name, university_id)')
      .eq('status', 'pending_approval')
      .eq('club.university_id', universityId)
      .order('start_time', ascending: true);

  return (response as List).map((json) => EventModel.fromJson(json)).toList();
});

final approvedEventsProvider = FutureProvider<List<EventModel>>((ref) async {
  final universityId = await ref.watch(adminUniversityIdProvider.future);
  final response = await SupabaseService.from(Tables.event)
      .select('*, club!club_id(university_id)')
      .eq('status', 'approved')
      .eq('club.university_id', universityId)
      .order('start_time', ascending: true);

  return (response as List).map((json) => EventModel.fromJson(json)).toList();
});

/// Checks each pending event against approved events and locked venues.
final pendingEventsWithConflictsProvider =
    FutureProvider<List<EventWithConflict>>((ref) async {
      final pending = await ref.watch(pendingEventsProvider.future);
      final approved = await ref.watch(approvedEventsProvider.future);

      // Watching allVenuesProvider ensures conflicts re-check whenever a venue is locked or unlocked.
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

/// Finds pending events that want the same venue and overlapping time as another pending event.
/// Approving one of them will automatically reject the others.
final pendingConflictRiskIdsProvider = Provider<Set<String>>((ref) {
  final asyncEvents = ref.watch(pendingEventsProvider);

  return asyncEvents.maybeWhen(
    data: (events) {
      final riskIds = <String>{};

      for (var i = 0; i < events.length; i++) {
        for (var j = i + 1; j < events.length; j++) {
          final a = events[i];
          final b = events[j];

          if (a.venueId == null || b.venueId == null) continue;
          if (a.venueId != b.venueId) continue;

          // Two events overlap when A starts before B ends and ends after B starts.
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
