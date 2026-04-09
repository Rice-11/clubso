/// Club health providers for the Admin Analytics dashboard — Optimized.
///
/// Now delegates to [analyticsDataProvider] to avoid duplicate queries.
/// The health score calculation still happens in Tier 2 (HealthScoreEngine),
/// but the data is fetched only once.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/models/club_model.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../../club_registry/providers/providers.dart';
import 'analytics_providers.dart';

/// Fetches all club health results by reusing [analyticsDataProvider].
///
/// Eliminates the duplicate pattern of fetching the full club + event tables
/// a second time — the analytics provider already computes health scores.
final clubHealthProvider = FutureProvider<List<HealthScoreResult>>((ref) async {
  final analyticsData = await ref.watch(analyticsDataProvider.future);
  return analyticsData.allClubResults;
});

/// Extended result combining HealthScoreResult and ClubModel properties for the dashboard widget.
class AtRiskClubData {
  final HealthScoreResult healthResult;
  final ClubModel club;
  final DateTime? lastEventDate;

  AtRiskClubData({
    required this.healthResult,
    required this.club,
    this.lastEventDate,
  });
}

/// Fetches at-risk clubs (< 30 score) that are currently active,
/// and includes their most recent event date.
final atRiskClubsProvider = FutureProvider<List<AtRiskClubData>>((ref) async {
  final healthResults = await ref.watch(clubHealthProvider.future);
  final allClubs = await ref.watch(adminClubListProvider.future);

  // Include both At Risk (30–59) and Ghost (<30) clubs — both require admin
  // action via the governance modal. At Risk clubs can be proactively marked
  // as Ghost; Ghost clubs may need Deactivation or Restoration (FR 2.3).
  final lowScoreIds = healthResults
      .where(
        (r) =>
            r.status == HealthStatus.ghost || r.status == HealthStatus.atRisk,
      )
      .map((r) => r.clubId)
      .toSet();

  // Cross-reference with active clubs in Supabase
  final activeAtRiskClubs = allClubs
      .where((c) => c.status == 'active' && lowScoreIds.contains(c.id))
      .toList();

  if (activeAtRiskClubs.isEmpty) return [];

  final clubIds = activeAtRiskClubs.map((c) => c.id).toList();

  // Fetch the latest event for each club
  final eventsResponse = await SupabaseService.client
      .from(Tables.event)
      .select('club_id, start_time')
      .inFilter('club_id', clubIds)
      .order('start_time', ascending: false);

  final latestEvents = <String, DateTime>{};
  for (final row in eventsResponse as List) {
    final cId = row['club_id'] as String;
    if (!latestEvents.containsKey(cId)) {
      latestEvents[cId] = DateTime.parse(row['start_time'] as String);
    }
  }

  // Build O(1) lookup map — avoids O(N²) firstWhere scan per club.
  final healthByClubId = {for (final r in healthResults) r.clubId: r};

  return activeAtRiskClubs.map((club) {
    return AtRiskClubData(
      healthResult: healthByClubId[club.id]!,
      club: club,
      lastEventDate: latestEvents[club.id],
    );
  }).toList();
});
