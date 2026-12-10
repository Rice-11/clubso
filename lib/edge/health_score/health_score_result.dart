/// Holds a club's calculated health score, status tier, and trend.
library;

enum HealthTrend {
  up,
  down,
  stable,
}

/// Health status based on overall score: Healthy (60+), At Risk (30-59), or Ghost (under 30).
enum HealthStatus {
  healthy('Healthy'),
  atRisk('At Risk'),
  ghost('Ghost');

  final String label;
  const HealthStatus(this.label);
}

class HealthScoreResult {
  static const int eventsTarget = 3;
  static const int membersTarget = 40;
  static const int postsTarget = 10;

  final String clubId;
  final String clubName;
  final double score;

  int get displayScore => score.round();

  /// Last completed semester's official score, if available.
  final double? previousScore;

  /// In-progress score for the current semester, if available.
  final double? currentScore;

  int get previousDisplayScore => (previousScore ?? score).round();
  int get currentDisplayScore => (currentScore ?? score).round();
  double get scoreDelta => (currentScore ?? score) - (previousScore ?? score);
  int get scoreDeltaDisplay => scoreDelta.round();

  final int? eventsCountCurrent;
  final int? eventsCountTotal;
  final int? membersCount;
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

  final HealthStatus status;
  final HealthTrend trend;

  /// Unweighted 0-100 category scores before applying weights.
  final double eventsScore;
  final double membersScore;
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

  /// Builds a result from a database health-score row.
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
