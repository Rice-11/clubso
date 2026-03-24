/// Output model for the Health Score Engine.
///
/// Tier 2 Logic — result of calculation, consumed directly by the UI.
library;

/// Trend direction for a club's health.
enum HealthTrend {
  /// Score is improving.
  up,

  /// Score is declining.
  down,

  /// Score is stable (or no previous data).
  stable,
}

/// Health status tier derived from the overall score.
///
/// Spec FR 2.2 / NFR-6 — three tiers only:
///   Healthy (≥60) / At Risk (30–59) / Ghost (<30)
enum HealthStatus {
  /// 60–100: Active, engaged club.
  healthy('Healthy'),

  /// 30–59: Club showing signs of decline; requires monitoring.
  atRisk('At Risk'),

  /// 0–29: Effectively inactive; flagged for review (FR 2.3).
  ghost('Ghost');

  final String label;
  const HealthStatus(this.label);
}

/// Complete result of a health score calculation.
class HealthScoreResult {
  /// Club identifier.
  final String clubId;

  /// Club display name.
  final String clubName;

  /// Overall health score (0–100).
  final double score;

  /// Rounded integer score for display.
  int get displayScore => score.round();

  /// Health status tier.
  final HealthStatus status;

  /// Trend direction.
  final HealthTrend trend;

  /// Pillar 1 — Events (40%): raw score before weighting (0–100).
  final double eventsScore;

  /// Pillar 2 — Active Members (40%): raw score before weighting (0–100).
  final double membersScore;

  /// Pillar 3 — Posts (20%): raw score before weighting (0–100).
  final double postsScore;

  HealthScoreResult({
    required this.clubId,
    required this.clubName,
    required this.score,
    required this.status,
    required this.trend,
    required this.eventsScore,
    required this.membersScore,
    required this.postsScore,
  });

  /// Deserializes a row returned by the `calculate_all_club_health` RPC.
  ///
  /// Expected JSON shape:
  /// ```json
  /// {
  ///   "club_id": "...",
  ///   "club_name": "...",
  ///   "score": 48.3,
  ///   "status": "At Risk",
  ///   "events_score": 33.3,
  ///   "members_score": 60.0,
  ///   "posts_score": 25.0
  /// }
  /// ```
  factory HealthScoreResult.fromRpc(Map<String, dynamic> json) {
    final statusStr = (json['status'] as String? ?? 'Ghost');
    final status = HealthStatus.values.firstWhere(
      (s) => s.label == statusStr,
      orElse: () => HealthStatus.ghost,
    );

    return HealthScoreResult(
      clubId:       (json['club_id']       as String?) ?? '',
      clubName:     (json['club_name']      as String?) ?? 'Unknown Club',
      score:        (json['score']          as num?)?.toDouble() ?? 0.0,
      status:       status,
      trend:        HealthTrend.stable, // server does not compute trend
      eventsScore:  (json['events_score']   as num?)?.toDouble() ?? 0.0,
      membersScore: (json['members_score']  as num?)?.toDouble() ?? 0.0,
      postsScore:   (json['posts_score']    as num?)?.toDouble() ?? 0.0,
    );
  }
}
