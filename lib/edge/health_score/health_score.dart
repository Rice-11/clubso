/// Club Health Score Engine for CLUBSO.
///
/// Tier 2 Logic — Pure Dart, no I/O dependencies.
/// Calculates a 0-100 health score using a weighted 3-pillar algorithm.
///
/// Weights:
///   - Recency     (30%): Recent event activity
///   - Engagement  (40%): Attendance-to-registration ratio
///   - Consistency (30%): Regularity across the semester
library;

import 'club_stats.dart';
import 'health_score_result.dart';

/// Static engine for calculating club health scores.
///
/// Usage:
/// ```dart
/// final stats = ClubStats(
///   clubId: 'abc',
///   clubName: 'Robotics Club',
///   totalEventsLast30Days: 3,
///   totalRegistrations: 50,
///   totalAttendances: 40,
///   activeMonths: 5,
/// );
/// final result = HealthScoreEngine.calculate(stats);
/// print('${result.displayScore} — ${result.status.label}');
/// ```
class HealthScoreEngine {
  // ── Weights ─────────────────────────────────────────
  static const double _recencyWeight = 0.30;
  static const double _engagementWeight = 0.40;
  static const double _consistencyWeight = 0.30;

  /// Maximum events in 30 days that gives a perfect recency score.
  /// 4 events/month ≈ 1 per week — a healthy benchmark.
  static const int _recencyCap = 4;

  /// Minimum score difference to count as a trend change.
  static const double _trendThreshold = 3.0;

  /// Calculate health score from raw club statistics.
  ///
  /// Returns [HealthScoreResult] with the overall score, per-pillar
  /// breakdowns, status tier, and trend direction.
  static HealthScoreResult calculate(ClubStats stats) {
    // ── Pillar 1: Recency (30%) ───────────────────────
    // How many events has the club hosted in the last 30 days?
    // Capped at _recencyCap for a perfect score.
    final recency = _clamp((stats.totalEventsLast30Days / _recencyCap) * 100);

    // ── Pillar 2: Engagement (40%) ────────────────────
    // Average attendance rate: attended / registered.
    // Returns 0 if no registrations exist (no data, no score).
    final engagement = stats.totalRegistrations > 0
        ? _clamp((stats.totalAttendances / stats.totalRegistrations) * 100)
        : 0.0;

    // ── Pillar 3: Consistency (30%) ───────────────────
    // How many months out of the semester had ≥ 1 event?
    final semester = stats.semesterMonths > 0 ? stats.semesterMonths : 6;
    final consistency = _clamp((stats.activeMonths / semester) * 100);

    // ── Weighted Score ────────────────────────────────
    final score =
        (recency * _recencyWeight) +
        (engagement * _engagementWeight) +
        (consistency * _consistencyWeight);

    // ── Status Tier ───────────────────────────────────
    final status = _statusFromScore(score);

    // ── Trend ─────────────────────────────────────────
    final trend = _trendFromScores(score, stats.previousScore);

    return HealthScoreResult(
      clubId: stats.clubId,
      clubName: stats.clubName,
      score: score,
      status: status,
      trend: trend,
      recencyScore: recency,
      engagementScore: engagement,
      consistencyScore: consistency,
    );
  }

  /// Batch-calculate health scores for multiple clubs.
  ///
  /// Returns results sorted by score descending (best clubs first).
  static List<HealthScoreResult> calculateAll(List<ClubStats> allStats) {
    final results = allStats.map(calculate).toList();
    results.sort((a, b) => b.score.compareTo(a.score));
    return results;
  }

  // ── Helpers ─────────────────────────────────────────

  /// Clamp a value to [0, 100].
  static double _clamp(double value) => value.clamp(0.0, 100.0);

  /// Map a score to a status tier.
  static HealthStatus _statusFromScore(double score) {
    if (score >= 80) return HealthStatus.elite;
    if (score >= 60) return HealthStatus.active;
    if (score >= 35) return HealthStatus.stagnant;
    return HealthStatus.atRisk;
  }

  /// Determine trend from current vs. previous score.
  static HealthTrend _trendFromScores(double current, double? previous) {
    if (previous == null) return HealthTrend.stable;
    final diff = current - previous;
    if (diff > _trendThreshold) return HealthTrend.up;
    if (diff < -_trendThreshold) return HealthTrend.down;
    return HealthTrend.stable;
  }
}
