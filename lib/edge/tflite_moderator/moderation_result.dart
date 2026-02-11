/// Content moderation result data class.
///
/// Returned by image scanning and can be used for text moderation
/// to provide a standardized result format.
library;

/// Result of a content moderation check.
///
/// Usage:
/// ```dart
/// final result = await Moderator.scanImage(myFile);
/// if (!result.isApproved) {
///   showError('Content flagged: ${result.reason}');
/// }
/// ```
class ModerationResult {
  const ModerationResult({
    required this.isApproved,
    required this.confidenceScore,
    this.reason,
  });

  /// Whether the content passed moderation.
  final bool isApproved;

  /// Confidence score from 0.0 (unsafe) to 1.0 (safe).
  final double confidenceScore;

  /// Human-readable reason if content was flagged.
  final String? reason;

  /// Content passed moderation.
  factory ModerationResult.approved({double confidenceScore = 1.0}) {
    return ModerationResult(isApproved: true, confidenceScore: confidenceScore);
  }

  /// Content was flagged.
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
