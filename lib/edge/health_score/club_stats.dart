/// Holds raw activity numbers for one club before its health score is calculated.
library;

class ClubStats {
  final String clubId;

  final String clubName;

  /// Approved or completed events hosted this semester.
  final int totalEventsSemester;

  /// Active members currently in the club.
  final int totalMembers;

  final int totalPosts;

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
