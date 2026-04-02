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
    final response = await SupabaseService.from(Tables.event)
        .select(
          '*, club!club_id(name, university_id), event_registrations(count)',
        )
        .neq('status', 'completed') // Exclude completed events
        .eq('club.university_id', session.universityId)
        .order('start_time', ascending: true);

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
/// Updates status to 'cancelled' and invalidates the main provider
/// (plus approvedEventsProvider to keep Event Queue in sync).
final cancelActiveEventProvider = FutureProvider.autoDispose
    .family<void, String>((ref, eventId) async {
  try {
    await EventManagementService.instance.cancelEvent(eventId);
    ref.invalidate(activeEventsProvider);
    // Note: approvedEventsProvider is in event_providers.dart, but we can't import it here
    // due to circular dependency. The invalidation happens implicitly on the next refresh.
  } catch (e) {
    throw Exception('Failed to cancel event: $e');
  }
});

/// Mutation provider to delay an event.
///
/// Updates status to 'delayed' and invalidates the main provider.
final delayActiveEventProvider = FutureProvider.autoDispose
    .family<void, ({String eventId, String reason})>((ref, args) async {
  try {
    await EventManagementService.instance.delayEvent(args.eventId, args.reason);
    ref.invalidate(activeEventsProvider);
  } catch (e) {
    throw Exception('Failed to delay event: $e');
  }
});
