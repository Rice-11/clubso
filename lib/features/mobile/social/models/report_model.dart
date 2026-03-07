import 'package:flutter/foundation.dart';

enum ContentType {
  post,
  comment;

  static ContentType fromString(String value) => switch (value) {
        'post' => post,
        'comment' => comment,
        _ => post,
      };

  String get value => switch (this) {
        post => 'post',
        comment => 'comment',
      };
}

/// Matches spec: pending → investigating → resolved / dismissed
enum ReportStatus {
  pending,
  investigating,
  resolved,
  dismissed;

  static ReportStatus fromString(String value) => switch (value) {
        'pending' => pending,
        'investigating' => investigating,
        'resolved' => resolved,
        'dismissed' => dismissed,
        _ => pending,
      };

  String get value => switch (this) {
        pending => 'pending',
        investigating => 'investigating',
        resolved => 'resolved',
        dismissed => 'dismissed',
      };

  String get displayLabel => switch (this) {
        pending => 'Pending',
        investigating => 'Under Review',
        resolved => 'Resolved',
        dismissed => 'Dismissed',
      };

  bool get isOpen => this == pending || this == investigating;
}

@immutable
class ReportModel {
  const ReportModel({
    required this.id,
    required this.reporterId,
    required this.contentType,
    required this.targetId,
    required this.reason,
    this.details,
    this.status = ReportStatus.pending,
    required this.createdAt,
    this.resolvedAt,
    // Joined
    this.reporterName,
  });

  final String id;
  final String reporterId;
  final ContentType contentType;

  /// ID of the post or comment being reported.
  final String targetId;

  final String reason;
  final String? details;
  final ReportStatus status;
  final DateTime createdAt;
  final DateTime? resolvedAt;

  // Joined from profile
  final String? reporterName;

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    final reporter = json['reporter'] as Map<String, dynamic>?;

    return ReportModel(
      id: json['id'] as String,
      reporterId: json['reporter_id'] as String,
      contentType:
          ContentType.fromString(json['content_type'] as String? ?? 'post'),
      targetId: json['target_id'] as String,
      reason: json['reason'] as String? ?? '',
      details: json['details'] as String?,
      status:
          ReportStatus.fromString(json['status'] as String? ?? 'pending'),
      createdAt: DateTime.parse(json['created_at'] as String),
      resolvedAt: json['resolved_at'] != null
          ? DateTime.parse(json['resolved_at'] as String)
          : null,
      reporterName: json['reporter_name'] as String? ??
          reporter?['full_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'reporter_id': reporterId,
        'content_type': contentType.value,
        'target_id': targetId,
        'reason': reason,
        'details': details,
        'status': status.value,
        'created_at': createdAt.toIso8601String(),
        'resolved_at': resolvedAt?.toIso8601String(),
      };
}
