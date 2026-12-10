/// Result returned by text and image moderation checks.
library;

class ModerationResult {
  const ModerationResult({
    required this.isApproved,
    required this.confidenceScore,
    this.reason,
  });

  final bool isApproved;

  /// Safety score from 0.0 (unsafe) to 1.0 (safe).
  final double confidenceScore;

  final String? reason;

  factory ModerationResult.approved({double confidenceScore = 1.0}) {
    return ModerationResult(isApproved: true, confidenceScore: confidenceScore);
  }

  factory ModerationResult.flagged(
    String reason, {
    double confidenceScore = 0.0,
  }) {
    return ModerationResult(
      isApproved: false,
      confidenceScore: confidenceScore,
      reason: reason,
    );
  }

  @override
  String toString() =>
      'ModerationResult(approved: $isApproved, confidence: '
      '${confidenceScore.toStringAsFixed(2)}, reason: $reason)';
}
