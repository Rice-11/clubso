/// Loads non-completed events for the admin's university and lets admins cancel or delay them.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/models/event_model.dart';
import '../../../../core/services/supabase_service.dart';
import '../../dashboard/providers/admin_session_provider.dart';
import '../services/event_management_service.dart';

class ActiveEventEntry {
  final EventModel event;
  final int registrationCount;

  const ActiveEventEntry({
    required this.event,
    required this.registrationCount,
  });
}

final activeEventsProvider = FutureProvider.autoDispose<List<ActiveEventEntry>>((
  ref,
) async {
  final session = await ref.watch(adminSessionProvider.future);

  try {
    // Cap at 500 events so huge universities do not run out of memory.
    final response = await SupabaseService.from(Tables.event)
        .select(
          '*, club!club_id(name, university_id), event_registrations(count)',
        )
        .neq('status', 'completed')
        .eq('club.university_id', session.universityId)
        .order('start_time', ascending: true)
        .limit(500);

    final entries = (response as List).map((e) {
      final row = e as Map<String, dynamic>;
      final event = EventModel.fromJson(row);

      final registrations = row['event_registrations'] as List?;
      final count = (registrations?.isNotEmpty ?? false)
          ? (registrations!.first['count'] as int?)
          : 0;

      return ActiveEventEntry(event: event, registrationCount: count ?? 0);
    }).toList();

    // Look up venue names for older events that only stored a venue ID.
    final unresolvedVenueIds = entries
        .map((entry) => entry.event)
        .where((event) {
          final venueId = event.venueId?.trim();
          final venueName = event.venueName?.trim();
          return venueId != null &&
              venueId.isNotEmpty &&
              (venueName == null || venueName.isEmpty);
        })
        .map((event) => event.venueId!.trim())
        .toSet()
        .toList(growable: false);

    if (unresolvedVenueIds.isEmpty) {
      return entries;
    }

    final venuesResponse = await SupabaseService.from(
      Tables.venues,
    ).select('id, name, building').inFilter('id', unresolvedVenueIds);

    final venueNameById = <String, String>{};
    for (final raw in (venuesResponse as List)) {
      final venue = raw as Map<String, dynamic>;
      final id = (venue['id'] as String?)?.trim();
      final name = (venue['name'] as String?)?.trim();
      final building = (venue['building'] as String?)?.trim();

      if (id == null || id.isEmpty || name == null || name.isEmpty) continue;

      venueNameById[id] = (building != null && building.isNotEmpty)
          ? '$name ($building)'
          : name;
    }

    if (venueNameById.isEmpty) {
      return entries;
    }

    return entries
        .map((entry) {
          final venueId = entry.event.venueId?.trim();
          if (venueId == null || venueId.isEmpty) return entry;

          final resolvedVenueName = venueNameById[venueId];
          if (resolvedVenueName == null || resolvedVenueName.isEmpty) {
            return entry;
          }

          return ActiveEventEntry(
            event: entry.event.copyWith(venueName: resolvedVenueName),
            registrationCount: entry.registrationCount,
          );
        })
        .toList(growable: false);
  } catch (e) {
    throw Exception('Failed to fetch active events: $e');
  }
});

/// Returns a function instead of a FutureProvider so the cancel call is not aborted if the screen closes.
final cancelActiveEventProvider = Provider<Future<void> Function(String)>((
  ref,
) {
  return (String eventId) async {
    await EventManagementService.instance.cancelEvent(eventId);
    ref.invalidate(activeEventsProvider);
    // Cannot import approvedEventsProvider here without a circular import; it updates on next refresh.
  };
});

/// Returns a function instead of a FutureProvider so the delay call is not aborted if the screen closes.
final delayActiveEventProvider =
    Provider<Future<void> Function(String, String)>((ref) {
      return (String eventId, String reason) async {
        await EventManagementService.instance.delayEvent(eventId, reason);
        ref.invalidate(activeEventsProvider);
      };
    });
