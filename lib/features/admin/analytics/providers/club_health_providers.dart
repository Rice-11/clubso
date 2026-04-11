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

const _sanctionedClubStatuses = {'inactive', 'ghost', 'suspended'};
const _governanceFollowUpActionTypes = {
  'CLUB_RESTORE',
  'CLUB_RECOVERY_PLAN',
  'CLUB_MONITORING_ACK',
};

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

/// Operationally sanctioned clubs where restore belongs.
class SanctionedClubData {
  final ClubModel club;
  final HealthScoreResult? healthResult;
  final DateTime? lastEventDate;

  SanctionedClubData({
    required this.club,
    required this.healthResult,
    this.lastEventDate,
  });
}

/// Follow-up tracker row for governance actions.
class ClubRestoreFollowUpData {
  final String clubId;
  final String clubName;
  final String actionType;
  final DateTime followUpReviewAt;
  final DateTime? recoveryDeadline;
  final DateTime actionLoggedAt;
  final bool isOverdue;

  ClubRestoreFollowUpData({
    required this.clubId,
    required this.clubName,
    required this.actionType,
    required this.followUpReviewAt,
    required this.recoveryDeadline,
    required this.actionLoggedAt,
    required this.isOverdue,
  });

  String get actionLabel => switch (actionType) {
    'CLUB_RECOVERY_PLAN' => 'Recovery Plan',
    'CLUB_MONITORING_ACK' => 'Acknowledge & Monitor',
    _ => 'Restore',
  };
}

Future<Map<String, DateTime>> _fetchLatestEventDatesForClubs(
  List<String> clubIds,
) async {
  if (clubIds.isEmpty) return const {};

  final eventsResponse = await SupabaseService.from(Tables.event)
      .select('club_id, start_time')
      .inFilter('club_id', clubIds)
      .order('start_time', ascending: false);

  final latestEvents = <String, DateTime>{};
  for (final row in eventsResponse as List) {
    final clubId = row['club_id'] as String?;
    final startTime = row['start_time'] as String?;
    if (clubId == null || startTime == null) continue;

    if (!latestEvents.containsKey(clubId)) {
      final parsed = DateTime.tryParse(startTime);
      if (parsed != null) {
        latestEvents[clubId] = parsed;
      }
    }
  }

  return latestEvents;
}

class _GovernanceFollowUpSnapshot {
  final String actionType;
  final DateTime followUpReviewAt;
  final DateTime? recoveryDeadline;
  final DateTime actionLoggedAt;

  const _GovernanceFollowUpSnapshot({
    required this.actionType,
    required this.followUpReviewAt,
    required this.recoveryDeadline,
    required this.actionLoggedAt,
  });
}

Future<Map<String, _GovernanceFollowUpSnapshot>>
_fetchLatestGovernanceFollowUpsByClub() async {
  final rows = await SupabaseService.from(Tables.auditLogs)
      .select('action_type, metadata, created_at')
      .eq('target_entity', 'club')
      .inFilter('action_type', _governanceFollowUpActionTypes.toList())
      .order('created_at', ascending: false)
      .limit(300);

  final followUpsByClub = <String, _GovernanceFollowUpSnapshot>{};

  for (final row in rows as List) {
    final metadata = row['metadata'] as Map<String, dynamic>?;
    if (metadata == null) continue;

    final clubId = metadata['club_id'] as String?;
    if (clubId == null || followUpsByClub.containsKey(clubId)) continue;

    final followUpRaw = metadata['follow_up_review_at'] as String?;
    final followUpDate = followUpRaw == null
        ? null
        : DateTime.tryParse(followUpRaw);
    if (followUpDate == null) continue;

    final recoveryRaw = metadata['recovery_deadline'] as String?;
    final recoveryDate = recoveryRaw == null
        ? null
        : DateTime.tryParse(recoveryRaw);
    final actionType = row['action_type'] as String? ?? 'UNKNOWN';
    final createdAtRaw = row['created_at'] as String?;
    final createdAt = createdAtRaw == null
        ? followUpDate.toUtc()
        : (DateTime.tryParse(createdAtRaw)?.toUtc() ?? followUpDate.toUtc());

    followUpsByClub[clubId] = _GovernanceFollowUpSnapshot(
      actionType: actionType,
      followUpReviewAt: followUpDate.toUtc(),
      recoveryDeadline: recoveryDate?.toUtc(),
      actionLoggedAt: createdAt,
    );
  }

  return followUpsByClub;
}

/// Fetches low-health active clubs and includes their most recent event date.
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

  // Clubs with an active governance follow-up window are considered addressed
  // for now and should not remain in "Action Required".
  final followUpsByClub = await _fetchLatestGovernanceFollowUpsByClub();
  final now = DateTime.now().toUtc();
  final deferredClubIds = followUpsByClub.entries
      .where((entry) => entry.value.followUpReviewAt.isAfter(now))
      .map((entry) => entry.key)
      .toSet();

  // Cross-reference with active clubs in Supabase.
  final activeAtRiskClubs = allClubs
      .where(
        (club) =>
            club.status.toLowerCase() == 'active' &&
            lowScoreIds.contains(club.id) &&
            !deferredClubIds.contains(club.id),
      )
      .toList();

  if (activeAtRiskClubs.isEmpty) return [];

  final latestEvents = await _fetchLatestEventDatesForClubs(
    activeAtRiskClubs.map((club) => club.id).toList(),
  );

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

/// Sanctioned queue where restore actions belong.
final sanctionedClubsProvider = FutureProvider<List<SanctionedClubData>>((
  ref,
) async {
  final allClubs = await ref.watch(adminClubListProvider.future);
  final healthResults = await ref.watch(clubHealthProvider.future);

  final sanctionedClubs = allClubs
      .where(
        (club) => _sanctionedClubStatuses.contains(club.status.toLowerCase()),
      )
      .toList();

  if (sanctionedClubs.isEmpty) return [];

  final latestEvents = await _fetchLatestEventDatesForClubs(
    sanctionedClubs.map((club) => club.id).toList(),
  );
  final healthByClubId = {
    for (final result in healthResults) result.clubId: result,
  };

  final queue =
      sanctionedClubs
          .map(
            (club) => SanctionedClubData(
              club: club,
              healthResult: healthByClubId[club.id],
              lastEventDate: latestEvents[club.id],
            ),
          )
          .toList()
        ..sort((a, b) {
          final statusCompare = a.club.status.compareTo(b.club.status);
          if (statusCompare != 0) return statusCompare;
          return a.club.name.toLowerCase().compareTo(b.club.name.toLowerCase());
        });

  return queue;
});

/// Governance follow-up tracker sourced from audit metadata.
final clubRestoreFollowUpsProvider =
    FutureProvider<List<ClubRestoreFollowUpData>>((ref) async {
      final allClubs = await ref.watch(adminClubListProvider.future);
      final followUpsByClub = await _fetchLatestGovernanceFollowUpsByClub();
      final activeClubById = {
        for (final club in allClubs)
          if (club.status.toLowerCase() == 'active') club.id: club,
      };

      final now = DateTime.now().toUtc();
      final followUps =
          followUpsByClub.entries
              .where((entry) => activeClubById.containsKey(entry.key))
              .map((entry) {
                final club = activeClubById[entry.key]!;
                final snapshot = entry.value;
                return ClubRestoreFollowUpData(
                  clubId: club.id,
                  clubName: club.name,
                  actionType: snapshot.actionType,
                  followUpReviewAt: snapshot.followUpReviewAt,
                  recoveryDeadline: snapshot.recoveryDeadline,
                  actionLoggedAt: snapshot.actionLoggedAt,
                  isOverdue: snapshot.followUpReviewAt.isBefore(now),
                );
              })
              .toList()
            ..sort((a, b) => a.followUpReviewAt.compareTo(b.followUpReviewAt));

      return followUps;
    });
