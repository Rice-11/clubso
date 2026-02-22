/// Input model for the Health Score Engine.
///
/// Tier 2 Logic — raw statistics fetched from the data layer.
/// The engine consumes this without knowing how the data was fetched.
library;

/// Raw club statistics used to calculate a health score.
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
/// ```
class ClubStats {
  /// Unique club identifier.
  final String clubId;

  /// Club display name.
  final String clubName;

  /// Number of events hosted in the last 30 days (Recency metric).
  final int totalEventsLast30Days;

  /// Total registrations across all events (Engagement denominator).
  final int totalRegistrations;

  /// Total attendances across all events (Engagement numerator).
  final int totalAttendances;

  /// Number of distinct months with ≥ 1 event (Consistency metric).
  final int activeMonths;

  /// Total months in the semester window (default 6).
  final int semesterMonths;

  /// Previous score snapshot for trend calculation (optional).
  final double? previousScore;

  ClubStats({
    required this.clubId,
    required this.clubName,
    required this.totalEventsLast30Days,
    required this.totalRegistrations,
    required this.totalAttendances,
    required this.activeMonths,
    this.semesterMonths = 6,
    this.previousScore,
  });
}
