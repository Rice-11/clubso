import 'package:flutter/foundation.dart';

/// Model for club appeal/suspension disputes.
///
/// Created when a student appeals a suspension or other disciplinary action.
@immutable
class ClubAppealModel {
  const ClubAppealModel({
    required this.id,
    required this.clubId,
    required this.submittedBy,
    required this.reason,
    required this.status,
    required this.submittedAt,
    this.resolvedAt,
    this.resolutionNotes,
  });

  final String id;
  final String clubId;
  final String submittedBy;
  final String reason;
  final String status; // 'pending', 'approved', 'rejected'
  final DateTime submittedAt;
  final DateTime? resolvedAt;
  final String? resolutionNotes;

  factory ClubAppealModel.fromJson(Map<String, dynamic> json) {
    return ClubAppealModel(
      id: json['id'] as String,
      clubId: json['club_id'] as String,
      submittedBy: json['submitted_by'] as String,
      reason: json['reason'] as String,
      status: json['status'] as String? ?? 'pending',
      submittedAt: DateTime.parse(json['submitted_at'] as String? ?? DateTime.now().toIso8601String()),
      resolvedAt: json['resolved_at'] != null ? DateTime.parse(json['resolved_at'] as String) : null,
      resolutionNotes: json['resolution_notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'club_id': clubId,
    'submitted_by': submittedBy,
    'reason': reason,
    'status': status,
    'submitted_at': submittedAt.toIso8601String(),
    if (resolvedAt != null) 'resolved_at': resolvedAt!.toIso8601String(),
    if (resolutionNotes != null) 'resolution_notes': resolutionNotes,
  };
}
