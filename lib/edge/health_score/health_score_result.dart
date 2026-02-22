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

/// Health status category derived from the overall score.
enum HealthStatus {
  /// 80-100: Top-performing club.
  elite('Elite'),

  /// 60-79: Healthy and active club.
  active('Active'),

  /// 35-59: Club showing signs of decline.
  stagnant('Stagnant'),

  /// 0-34: Club at risk of becoming inactive.
  atRisk('At-Risk');

  final String label;
  const HealthStatus(this.label);
}

/// Complete result of a health score calculation.
class HealthScoreResult {
  /// Club identifier.
  final String clubId;

  /// Club display name.
  final String clubName;

  /// Overall health score (0-100).
  final double score;

  /// Rounded integer score for display.
  int get displayScore => score.round();

  /// Health status category.
  final HealthStatus status;

  /// Trend direction.
  final HealthTrend trend;

  /// Individual pillar scores (0-100 each, before weighting).
  final double recencyScore;
  final double engagementScore;
  final double consistencyScore;

  HealthScoreResult({
    required this.clubId,
    required this.clubName,
    required this.score,
    required this.status,
    required this.trend,
    required this.recencyScore,
    required this.engagementScore,
    required this.consistencyScore,
  });
}
