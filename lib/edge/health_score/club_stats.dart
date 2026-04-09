/// Input model for the Health Score Engine.
///
/// Tier 2 Logic — raw statistics fetched from the data layer.
/// The engine consumes this without knowing how the data was fetched.
library;

/// Raw club statistics used to calculate a health score (FR 2.2).
///
/// Three pillars — Events (40%), Members (40%), Posts (20%):
///
/// ```dart
/// final stats = ClubStats(
///   clubId: 'abc',
///   clubName: 'Robotics Club',
///   totalEventsSemester: 3,
///   totalMembers: 40,
///   totalPosts: 10,
/// );
/// final result = HealthScoreEngine.calculate(stats);
/// ```
class ClubStats {
  /// Unique club identifier.
  final String clubId;

  /// Club display name.
  final String clubName;

  /// Pillar 1 — Total approved/completed events hosted this semester.
  final int totalEventsSemester;

  /// Pillar 2 — Total current active club members.
  final int totalMembers;

  /// Pillar 3 — Total posts published by the club this semester.
  final int totalPosts;

  /// Previous score snapshot for trend calculation (optional).
  final double? previousScore;

  ClubStats({
    required this.clubId,
    required this.clubName,
    required this.totalEventsSemester,
    required this.totalMembers,
    required this.totalPosts,
    this.previousScore,
  });
}
