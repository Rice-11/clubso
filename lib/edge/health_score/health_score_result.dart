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
  static const int eventsTarget = 3;
  static const int membersTarget = 40;
  static const int postsTarget = 10;

  /// Club identifier.
  final String clubId;

  /// Club display name.
  final String clubName;

  /// Overall health score (0–100).
  final double score;

  /// Rounded integer score for display.
  int get displayScore => score.round();

  /// Previous completed-semester score (official baseline), when provided.
  final double? previousScore;

  /// Current in-semester provisional score, when provided.
  final double? currentScore;

  /// Previous score rounded for display.
  int get previousDisplayScore => (previousScore ?? score).round();

  /// Current score rounded for display.
  int get currentDisplayScore => (currentScore ?? score).round();

  /// Current minus previous score.
  double get scoreDelta => (currentScore ?? score) - (previousScore ?? score);

  /// Rounded score delta for compact UI.
  int get scoreDeltaDisplay => scoreDelta.round();

  /// Current semester event count from RPC payload.
  final int? eventsCountCurrent;

  /// Total event count (all-time) from RPC payload.
  final int? eventsCountTotal;

  /// Current overall member count from RPC payload.
  final int? membersCount;

  /// Current semester post count from RPC payload.
  final int? postsCountCurrent;

  int get displayEventsCount =>
      eventsCountTotal ??
      eventsCountCurrent ??
      ((eventsScore / 100) * eventsTarget).round().clamp(0, eventsTarget);

  int get currentEventsCount =>
      eventsCountCurrent ??
      ((eventsScore / 100) * eventsTarget).round().clamp(0, eventsTarget);

  int get currentMembersCount =>
      membersCount ??
      ((membersScore / 100) * membersTarget).round().clamp(0, membersTarget);

  int get currentPostsCount =>
      postsCountCurrent ??
      ((postsScore / 100) * postsTarget).round().clamp(0, postsTarget);

  /// Health status tier.
  final HealthStatus status;

  /// Trend direction.
  final HealthTrend trend;

  /// Pillar 1 — Events (40%): raw score before weighting (0–100).
  final double eventsScore;

  /// Pillar 2 — Members (40%): raw score before weighting (0–100).
  final double membersScore;

  /// Pillar 3 — Posts (20%): raw score before weighting (0–100).
  final double postsScore;

  HealthScoreResult({
    required this.clubId,
    required this.clubName,
    required this.score,
    this.previousScore,
    this.currentScore,
    this.eventsCountCurrent,
    this.eventsCountTotal,
    this.membersCount,
    this.postsCountCurrent,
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
  ///   "score": 62.0,
  ///   "previous_score": 62.0,
  ///   "current_score": 70.0,
  ///   "score_delta": 8.0,
  ///   "trend": "up",
  ///   "status": "At Risk",
  ///   "events_score": 33.3,
  ///   "members_score": 60.0,
  ///   "posts_score": 25.0
  /// }
  /// ```
  factory HealthScoreResult.fromRpc(Map<String, dynamic> json) {
    final statusStr = (json['status'] as String? ?? 'Ghost');
    final status = HealthStatus.values.firstWhere(
      (s) => _normalizeStatusLabel(s.label) == _normalizeStatusLabel(statusStr),
      orElse: () => HealthStatus.ghost,
    );

    final score = (json['score'] as num?)?.toDouble() ?? 0.0;
    final previousScore = (json['previous_score'] as num?)?.toDouble();
    final currentScore = (json['current_score'] as num?)?.toDouble();
    final deltaFromPayload = (json['score_delta'] as num?)?.toDouble();
    final delta =
        deltaFromPayload ??
        ((currentScore ?? score) - (previousScore ?? score));
    final trend = _trendFromRpc(json['trend'] as String?, delta);

    return HealthScoreResult(
      clubId: (json['club_id'] as String?) ?? '',
      clubName: (json['club_name'] as String?) ?? 'Unknown Club',
      score: score,
      previousScore: previousScore,
      currentScore: currentScore,
      eventsCountCurrent: (json['events_count_current'] as num?)?.toInt(),
      eventsCountTotal: (json['events_count_total'] as num?)?.toInt(),
      membersCount: (json['members_count'] as num?)?.toInt(),
      postsCountCurrent: (json['posts_count_current'] as num?)?.toInt(),
      status: status,
      trend: trend,
      eventsScore: (json['events_score'] as num?)?.toDouble() ?? 0.0,
      membersScore: (json['members_score'] as num?)?.toDouble() ?? 0.0,
      postsScore: (json['posts_score'] as num?)?.toDouble() ?? 0.0,
    );
  }

  static String _normalizeStatusLabel(String value) =>
      value.trim().toLowerCase().replaceAll('-', ' ');

  static HealthTrend _trendFromRpc(String? trend, double delta) {
    final normalized = trend?.trim().toLowerCase();
    switch (normalized) {
      case 'up':
        return HealthTrend.up;
      case 'down':
        return HealthTrend.down;
      case 'stable':
        return HealthTrend.stable;
      default:
        if (delta > 3.0) return HealthTrend.up;
        if (delta < -3.0) return HealthTrend.down;
        return HealthTrend.stable;
    }
  }
}
