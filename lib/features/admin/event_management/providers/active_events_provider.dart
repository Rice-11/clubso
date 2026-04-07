/// Active Events Providers for the Admin Dashboard.
///
/// Fetches all non-completed events (approved, published, delayed, draft, pending, cancelled, rejected)
/// scoped to the current admin's university.
///
/// Provides search, sort, and filter capabilities.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/models/event_model.dart';
import '../../../../core/services/supabase_service.dart';
import '../../dashboard/providers/admin_session_provider.dart';
import '../services/event_management_service.dart';

/// Wrapper to carry event data + registration count.
class ActiveEventEntry {
  final EventModel event;
  final int registrationCount;

  const ActiveEventEntry({
    required this.event,
    required this.registrationCount,
  });
}

/// Fetches all non-completed events for the current university.
///
/// Statuses included: draft, pending_approval, approved, published, delayed, cancelled, rejected.
/// Excludes: completed.
///
/// Includes a count of registrations via PostgREST aggregate join.
/// Ordered by start_time ascending.
final activeEventsProvider = FutureProvider.autoDispose<List<ActiveEventEntry>>((ref) async {
  final session = await ref.watch(adminSessionProvider.future);

  try {
    // Fetch events with registration count using aggregate join
    // Limited to first 500 to prevent memory exhaustion with large event counts
    final response = await SupabaseService.from(Tables.event)
        .select(
          '*, club!club_id(name, university_id), event_registrations(count)',
        )
        .neq('status', 'completed') // Exclude completed events
        .eq('club.university_id', session.universityId)
        .order('start_time', ascending: true)
        .limit(500);

    return (response as List).map((e) {
      final event = EventModel.fromJson(e as Map<String, dynamic>);

      // Extract registration count from the aggregate join
      final registrations = e['event_registrations'] as List?;
      final count = (registrations?.isNotEmpty ?? false)
          ? (registrations!.first['count'] as int?)
          : 0;

      return ActiveEventEntry(
        event: event,
        registrationCount: count ?? 0,
      );
    }).toList();
  } catch (e) {
    throw Exception('Failed to fetch active events: $e');
  }
});

/// Mutation provider to cancel an event.
///
/// Returns a function that cancels the event and invalidates the main provider.
/// This pattern avoids FutureProvider.autoDispose disposal issues during async operations.
final cancelActiveEventProvider =
    Provider<Future<void> Function(String)>((ref) {
      return (String eventId) async {
        await EventManagementService.instance.cancelEvent(eventId);
        ref.invalidate(activeEventsProvider);
        // Note: approvedEventsProvider is in event_providers.dart, but we can't import it here
        // due to circular dependency. The invalidation happens implicitly on the next refresh.
      };
    });

/// Mutation provider to delay an event.
///
/// Returns a function that delays the event with a reason and invalidates the main provider.
/// This pattern avoids FutureProvider.autoDispose disposal issues during async operations.
final delayActiveEventProvider =
    Provider<Future<void> Function(String, String)>((ref) {
      return (String eventId, String reason) async {
        await EventManagementService.instance.delayEvent(eventId, reason);
        ref.invalidate(activeEventsProvider);
      };
    });
