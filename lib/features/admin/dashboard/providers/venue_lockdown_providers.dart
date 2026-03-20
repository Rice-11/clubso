/// Venue lockdown providers — Granular Facility Lockdown (FR 1.2b).
///
/// Allows Super Admins to individually place venues under maintenance
/// without triggering a campus-wide emergency. Each mutation is audit-logged.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../mobile/event/models/venue_model.dart';

// ============================================================
// Data — live venue list
// ============================================================

/// Fetches all venues from Supabase, ordered by name.
///
/// Automatically invalidated after every lockdown / unlock mutation so
/// both the Safety Center UI and the ConflictEngine always see fresh data.
final allVenuesProvider = FutureProvider<List<VenueModel>>((ref) async {
  final response = await SupabaseService.from(Tables.venues)
      .select()
      .order('name', ascending: true);
  return (response as List).map((json) => VenueModel.fromJson(json)).toList();
});

// ============================================================
// Derived — locked venue IDs consumed by the ConflictEngine
// ============================================================

/// Set of venue UUIDs currently offline (is_available = false).
///
/// Consumed by [pendingEventsWithConflictsProvider] to flag any proposed
/// event in a locked venue before schedule-overlap checks are run.
final lockedVenueIdsProvider = Provider<Set<String>>((ref) {
  return ref.watch(allVenuesProvider).maybeWhen(
    data: (venues) =>
        venues.where((v) => !v.isAvailable).map((v) => v.id).toSet(),
    orElse: () => <String>{},
  );
});

// ============================================================
// Mutations
// ============================================================

/// Places a venue into maintenance lockdown (is_available → false).
///
/// Writes a VENUE_LOCKDOWN audit entry and invalidates [allVenuesProvider].
final lockdownVenueProvider =
    Provider<Future<void> Function(String, String)>((ref) {
  return (String venueId, String venueName) async {
    await SupabaseService.from(Tables.venues)
        .update({'is_available': false})
        .eq('id', venueId);
    AuditService.instance.logAction(
      action: 'VENUE_LOCKDOWN',
      entity: 'venue',
      description: 'Venue "$venueName" placed under maintenance lockdown.',
      metadata: {'venue_id': venueId, 'venue_name': venueName},
    );
    ref.invalidate(allVenuesProvider);
  };
});

/// Restores a venue to active status (is_available → true).
///
/// Writes a VENUE_UNLOCK audit entry and invalidates [allVenuesProvider].
final unlockVenueProvider =
    Provider<Future<void> Function(String, String)>((ref) {
  return (String venueId, String venueName) async {
    await SupabaseService.from(Tables.venues)
        .update({'is_available': true})
        .eq('id', venueId);
    AuditService.instance.logAction(
      action: 'VENUE_UNLOCK',
      entity: 'venue',
      description: 'Venue "$venueName" restored to active status.',
      metadata: {'venue_id': venueId, 'venue_name': venueName},
    );
    ref.invalidate(allVenuesProvider);
  };
});
