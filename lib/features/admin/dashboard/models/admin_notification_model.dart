/// Admin notification model for the dashboard.
///
/// Represents a notification displayed in the admin notification panel.
/// Scoped by university_id and tracks read/unread status per admin.
library;

import 'package:flutter/foundation.dart';

/// Notification type for admin alerts.
enum AdminNotificationType {
  /// Venue scheduling conflict detected.
  conflictAlert,

  /// Club health score dropped to At-Risk.
  healthWarning,

  /// Event pending approval.
  eventPending,

  /// Club registration pending review.
  clubPending,

  /// Flagged content requires moderation.
  contentModeration,

  /// Generic informational notification.
  info,
}

/// Admin notification model.
@immutable
class AdminNotificationModel {
  const AdminNotificationModel({
    required this.id,
    required this.univerityId,
    required this.adminId,
    required this.type,
    required this.title,
    required this.body,
    this.referenceId,
    this.referenceType,
    required this.isRead,
    required this.createdAt,
    this.readAt,
  });

  /// Unique ID for the notification.
  final String id;

  /// University this notification belongs to.
  final String univerityId;

  /// Admin ID (null if broadcast to all admins in the university).
  final String? adminId;

  /// Notification type.
  final AdminNotificationType type;

  /// Notification title.
  final String title;

  /// Notification body/message.
  final String body;

  /// Related entity ID (event, club, post, etc.).
  final String? referenceId;

  /// Related entity type (event, club, post, etc.).
  final String? referenceType;

  /// Whether this notification has been read by this admin.
  final bool isRead;

  /// When this notification was created.
  final DateTime createdAt;

  /// When this notification was read (null if unread).
  final DateTime? readAt;

  factory AdminNotificationModel.fromJson(Map<String, dynamic> json) {
    return AdminNotificationModel(
      id: json['id'] as String,
      univerityId: json['university_id'] as String,
      adminId: json['admin_id'] as String?,
      type: _parseType(json['type'] as String?),
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      referenceId: json['reference_id'] as String?,
      referenceType: json['reference_type'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      readAt: json['read_at'] != null
          ? DateTime.parse(json['read_at'] as String)
          : null,
    );
  }

  static AdminNotificationType _parseType(String? typeStr) {
    return switch (typeStr) {
      'conflict_alert' => AdminNotificationType.conflictAlert,
      'health_warning' => AdminNotificationType.healthWarning,
      'event_pending' => AdminNotificationType.eventPending,
      'club_pending' => AdminNotificationType.clubPending,
      'content_moderation' => AdminNotificationType.contentModeration,
      _ => AdminNotificationType.info,
    };
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'university_id': univerityId,
    'admin_id': adminId,
    'type': _typeToString(type),
    'title': title,
    'body': body,
    'reference_id': referenceId,
    'reference_type': referenceType,
    'is_read': isRead,
    'created_at': createdAt.toIso8601String(),
    'read_at': readAt?.toIso8601String(),
  };

  static String _typeToString(AdminNotificationType type) {
    return switch (type) {
      AdminNotificationType.conflictAlert => 'conflict_alert',
      AdminNotificationType.healthWarning => 'health_warning',
      AdminNotificationType.eventPending => 'event_pending',
      AdminNotificationType.clubPending => 'club_pending',
      AdminNotificationType.contentModeration => 'content_moderation',
      AdminNotificationType.info => 'info',
    };
  }

  AdminNotificationModel copyWith({
    String? id,
    String? univerityId,
    String? adminId,
    AdminNotificationType? type,
    String? title,
    String? body,
    String? referenceId,
    String? referenceType,
    bool? isRead,
    DateTime? createdAt,
    DateTime? readAt,
  }) {
    return AdminNotificationModel(
      id: id ?? this.id,
      univerityId: univerityId ?? this.univerityId,
      adminId: adminId ?? this.adminId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      referenceId: referenceId ?? this.referenceId,
      referenceType: referenceType ?? this.referenceType,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAt ?? this.readAt,
    );
  }
}
