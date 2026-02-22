/// Club health providers for the Admin Analytics dashboard.
///
/// Tier 3 Data — fetches club statistics from Supabase,
/// then delegates scoring to the HealthScoreEngine (Tier 2).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../edge/health_score/club_stats.dart';
import '../../../../edge/health_score/health_score.dart';
import '../../../../edge/health_score/health_score_result.dart';

/// Fetches all clubs, computes statistics, and returns scored results.
///
/// The provider handles all Supabase queries, then hands off pure data
/// to [HealthScoreEngine.calculateAll] — keeping math in Tier 2.
final clubHealthProvider = FutureProvider<List<HealthScoreResult>>((ref) async {
  // 1. Fetch all clubs
  final clubs = await SupabaseService.from(Tables.club).select('id, name');

  // 2. Semester window: last 6 months
  final now = DateTime.now();
  final semesterStart = DateTime(now.year, now.month - 6, now.day);
  final thirtyDaysAgo = now.subtract(const Duration(days: 30));

  // 3. Fetch all approved events in the semester window once
  final allEvents = await SupabaseService.from(Tables.event)
      .select('id, club_id, start_time')
      .eq('status', 'approved')
      .gte('start_time', semesterStart.toIso8601String());

  // 4. Fetch all event registrations for those events
  final eventIds = (allEvents as List).map((e) => e['id'] as String).toList();

  List<dynamic> allRegistrations = [];
  if (eventIds.isNotEmpty) {
    // TODO: Add 'attended' column to event_registrations when attendance
    // tracking is implemented. For now, only fetch event_id.
    allRegistrations = await SupabaseService.from(
      Tables.eventRegistrations,
    ).select('event_id').inFilter('event_id', eventIds);
  }

  // 5. Build stats for each club
  final statsList = <ClubStats>[];

  for (final club in (clubs as List)) {
    final clubId = club['id'] as String;
    final clubName = (club['name'] as String?) ?? 'Unknown Club';

    // Filter events for this club
    final clubEvents = (allEvents as List)
        .where((e) => e['club_id'] == clubId)
        .toList();

    // Recency: events in last 30 days
    final recentEvents = clubEvents.where((e) {
      final startTime = DateTime.parse(e['start_time'] as String);
      return startTime.isAfter(thirtyDaysAgo);
    }).length;

    // Consistency: distinct months with ≥ 1 event
    final activeMonthSet = <String>{};
    for (final e in clubEvents) {
      final startTime = DateTime.parse(e['start_time'] as String);
      activeMonthSet.add('${startTime.year}-${startTime.month}');
    }

    // Engagement: registrations and attendances for this club's events
    final clubEventIds = clubEvents.map((e) => e['id'] as String).toSet();
    final clubRegistrations = allRegistrations.where(
      (r) => clubEventIds.contains(r['event_id'] as String),
    );

    final totalRegistrations = clubRegistrations.length;
    // No 'attended' column yet — assume all registrants attended
    final totalAttendances = totalRegistrations;

    statsList.add(
      ClubStats(
        clubId: clubId,
        clubName: clubName,
        totalEventsLast30Days: recentEvents,
        totalRegistrations: totalRegistrations,
        totalAttendances: totalAttendances,
        activeMonths: activeMonthSet.length,
      ),
    );
  }

  // 6. Delegate to the engine (Tier 2) — returns sorted by score desc
  return HealthScoreEngine.calculateAll(statsList);
});
