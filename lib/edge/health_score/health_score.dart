/// Club Health Score Engine for CLUBSO.
///
/// Tier 2 Logic — Pure Dart, no I/O dependencies.
/// Calculates a 0–100 health score using a weighted 3-pillar algorithm.
///
/// Weights (FR 2.2 — spec-compliant):
///   - Events          (40%): Total approved events this semester
///   - Active Members  (40%): Members who attended ≥1 event / total members
///   - Posts           (20%): Total posts published this semester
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
///   totalEventsSemester: 8,
///   activeMembers: 30,
///   totalMembers: 50,
///   totalPosts: 12,
/// );
/// final result = HealthScoreEngine.calculate(stats);
/// print('${result.displayScore} — ${result.status.label}');
/// ```
class HealthScoreEngine {
  // ── Weights (must sum to 1.0) ────────────────────────
  static const double _eventsWeight  = 0.40;
  static const double _membersWeight = 0.40;
  static const double _postsWeight   = 0.20;

  /// Perfect-score cap for events per semester (≈ 2 events/month × 6 months).
  static const int _eventsCap = 12;

  /// Perfect-score cap for posts per semester (≈ 4 posts/month × 6 months).
  static const int _postsCap = 24;

  /// Minimum score delta to register a trend change.
  static const double _trendThreshold = 3.0;

  /// Calculate health score from raw club statistics.
  ///
  /// Returns [HealthScoreResult] with the overall score, per-pillar
  /// breakdowns, status tier, and trend direction.
  static HealthScoreResult calculate(ClubStats stats) {
    // ── Pillar 1: Events (40%) ────────────────────────
    // How many events has the club run this semester?
    // Perfect score at _eventsCap (12) events.
    final events = _clamp((stats.totalEventsSemester / _eventsCap) * 100);

    // ── Pillar 2: Active Members (40%) ───────────────
    // Ratio of members who actually attended ≥1 event.
    // Returns 0 if the club has no members yet.
    final members = stats.totalMembers > 0
        ? _clamp((stats.activeMembers / stats.totalMembers) * 100)
        : 0.0;

    // ── Pillar 3: Posts (20%) ─────────────────────────
    // How many posts has the club published this semester?
    // Perfect score at _postsCap (24) posts.
    final posts = _clamp((stats.totalPosts / _postsCap) * 100);

    // ── Weighted Score ────────────────────────────────
    final score =
        (events  * _eventsWeight) +
        (members * _membersWeight) +
        (posts   * _postsWeight);

    // ── Status Tier ───────────────────────────────────
    final status = _statusFromScore(score);

    // ── Trend ─────────────────────────────────────────
    final trend = _trendFromScores(score, stats.previousScore);

    return HealthScoreResult(
      clubId:       stats.clubId,
      clubName:     stats.clubName,
      score:        score,
      status:       status,
      trend:        trend,
      eventsScore:  events,
      membersScore: members,
      postsScore:   posts,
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
