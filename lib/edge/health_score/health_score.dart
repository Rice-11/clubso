/// Club Health Score Engine for CLUBSO.
///
/// Tier 2 Logic — Pure Dart, no I/O dependencies.
/// Calculates a 0–100 health score using a weighted 3-pillar algorithm.
///
/// Weights (FR 2.2 — spec-compliant):
///   - Events   (40%): Total approved events this semester (target: 3)
///   - Members  (40%): Total active members overall (target: 40)
///   - Posts    (20%): Total posts published this semester (target: 10)
///
/// Tiers (NFR-6):
///   - Healthy  ≥ 60
///   - At Risk  30–59
///   - Ghost    < 30   (triggers FR 2.3 ghost-club flag)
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
///   totalEventsSemester: 3,
///   totalMembers: 42,
///   totalPosts: 10,
/// );
/// final result = HealthScoreEngine.calculate(stats);
/// print('${result.displayScore} — ${result.status.label}');
/// ```
class HealthScoreEngine {
  // ── Weights (must sum to 1.0) ────────────────────────
  static const double _eventsWeight = 0.40;
  static const double _membersWeight = 0.40;
  static const double _postsWeight = 0.20;

  /// Perfect-score cap for events per semester.
  static const int _eventsCap = 3;

  /// Perfect-score cap for total active members.
  static const int _membersCap = 40;

  /// Perfect-score cap for posts per semester.
  static const int _postsCap = 10;

  /// Minimum score delta to register a trend change.
  static const double _trendThreshold = 3.0;

  /// Calculate health score from raw club statistics.
  ///
  /// Returns [HealthScoreResult] with the overall score, per-pillar
  /// breakdowns, status tier, and trend direction.
  static HealthScoreResult calculate(ClubStats stats) {
    // ── Pillar 1: Events (40%) ────────────────────────
    // How many events has the club run this semester?
    // Perfect score at _eventsCap (3) events.
    final events = _clamp((stats.totalEventsSemester / _eventsCap) * 100);

    // ── Pillar 2: Members (40%) ───────────────────────
    // Total active members against target membership size.
    final members = _clamp((stats.totalMembers / _membersCap) * 100);

    // ── Pillar 3: Posts (20%) ─────────────────────────
    // How many posts has the club published this semester?
    // Perfect score at _postsCap (10) posts.
    final posts = _clamp((stats.totalPosts / _postsCap) * 100);

    // ── Weighted Score ────────────────────────────────
    final score =
        (events * _eventsWeight) +
        (members * _membersWeight) +
        (posts * _postsWeight);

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
      eventsScore: events,
      membersScore: members,
      postsScore: posts,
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

  static double _clamp(double value) => value.clamp(0.0, 100.0);

  /// Map a score to a spec-compliant status tier (NFR-6).
  static HealthStatus _statusFromScore(double score) {
    if (score >= 60) return HealthStatus.healthy;
    if (score >= 30) return HealthStatus.atRisk;
    return HealthStatus.ghost;
  }

  static HealthTrend _trendFromScores(double current, double? previous) {
    if (previous == null) return HealthTrend.stable;
    final diff = current - previous;
    if (diff > _trendThreshold) return HealthTrend.up;
    if (diff < -_trendThreshold) return HealthTrend.down;
    return HealthTrend.stable;
  }
}
