/// Lets super admins lock or unlock individual venues for maintenance, with audit logging.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../mobile/event/models/venue_model.dart';

final allVenuesProvider = FutureProvider<List<VenueModel>>((ref) async {
  final response = await SupabaseService.from(Tables.venues)
      .select()
      .order('name', ascending: true);
  return (response as List).map((json) => VenueModel.fromJson(json)).toList();
});

/// Venues currently offline (is_available = false), used to flag conflicting events.
final lockedVenueIdsProvider = Provider<Set<String>>((ref) {
  return ref.watch(allVenuesProvider).maybeWhen(
    data: (venues) =>
        venues.where((v) => !v.isAvailable).map((v) => v.id).toSet(),
    orElse: () => <String>{},
  );
});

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
