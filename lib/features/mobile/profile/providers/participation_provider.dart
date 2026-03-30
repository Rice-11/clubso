/// Participation summary (co-curricular portfolio) provider.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../../badges/models/badge_model.dart';
import '../../event/models/event_registration_model.dart';

// ─────────────────────────────────────────
// Summary model
// ─────────────────────────────────────────

class ParticipationSummary {
  const ParticipationSummary({
    this.eventsAttended = 0,
    this.volunteerHours = 0,
    this.clubsJoined = 0,
    this.badgesEarned = const [],
    this.registrations = const [],
  });

  final int eventsAttended;
  final int volunteerHours;
  final int clubsJoined;
  final List<EarnedBadgeModel> badgesEarned;
  final List<EventRegistrationModel> registrations;
}

// ─────────────────────────────────────────
// Provider
// ─────────────────────────────────────────

final participationSummaryProvider =
    FutureProvider.family<ParticipationSummary, String>((ref, profileId) async {
      final client = SupabaseService.client;

      try {
        // Fetch attended event registrations
        final registrationData = await client
            .from(Tables.eventRegistrations)
            .select('''
          *,
          event:event(
            id, title, start_time, end_time, event_type,
            club:club(id, name)
          )
          ''')
            .eq('profile_id', profileId)
            .eq('status', 'attended')
            .order('checked_in_at', ascending: false);

        final registrations = (registrationData as List)
            .map((e) => EventRegistrationModel.fromJson(e))
            .toList();

        // Count volunteer event hours (approximate: assume 2h per volunteer event)
        final volunteerCount = registrations
            .where((r) => r.eventType == 'volunteer')
            .length;

        // Fetch earned badges
        final badgeData = await client
            .from(Tables.earnedBadges)
            .select('''
          *,
          badge:badges(id, name, description, category, icon_url)
          ''')
            .eq('profile_id', profileId)
            .order('earned_at', ascending: false);

        final badges = (badgeData as List)
            .map((e) => EarnedBadgeModel.fromJson(e))
            .toList();

        // Count active memberships
        final membershipData = await client
            .from(Tables.clubMemberships)
            .select('id')
            .eq('profile_id', profileId)
            .eq('status', 'active')
            .count(CountOption.exact);

        return ParticipationSummary(
          eventsAttended: registrations.length,
          volunteerHours: registrations
              .where((r) => r.eventType == 'volunteer')
              .fold(0, (sum, r) {
                final start = r.eventStartTime;
                final end = r.eventEndTime;
                if (start == null || end == null) return sum + 2;
                return sum + end.difference(start).inHours;
              }),
          clubsJoined: membershipData.count,
          badgesEarned: badges,
          registrations: registrations,
        );
      } on PostgrestException catch (e) {
        throw NetworkException.serverError(e.message);
      }
    });
