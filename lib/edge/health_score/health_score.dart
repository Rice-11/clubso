/// Gives each club a 0-100 health score from its events (40%), members (40%), and posts (20%).
/// 60+ is Healthy, 30-59 is At Risk, and under 30 is a Ghost club.
library;

import 'club_stats.dart';
import 'health_score_result.dart';

class HealthScoreEngine {
  // Weights must add up to 1.0.
  static const double _eventsWeight = 0.40;
  static const double _membersWeight = 0.40;
  static const double _postsWeight = 0.20;

  // Target numbers needed for a 100% score in each area.
  static const int _eventsCap = 3;
  static const int _membersCap = 40;
  static const int _postsCap = 10;

  // Minimum score change needed before a club's trend counts as up or down.
  static const double _trendThreshold = 3.0;

  static HealthScoreResult calculate(ClubStats stats) {
    final events = _clamp((stats.totalEventsSemester / _eventsCap) * 100);
    final members = _clamp((stats.totalMembers / _membersCap) * 100);
    final posts = _clamp((stats.totalPosts / _postsCap) * 100);

    final score =
        (events * _eventsWeight) +
        (members * _membersWeight) +
        (posts * _postsWeight);

    final status = _statusFromScore(score);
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

  /// Scores all clubs and sorts them from highest to lowest.
  static List<HealthScoreResult> calculateAll(List<ClubStats> allStats) {
    final results = allStats.map(calculate).toList();
    results.sort((a, b) => b.score.compareTo(a.score));
    return results;
  }

  static double _clamp(double value) => value.clamp(0.0, 100.0);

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
