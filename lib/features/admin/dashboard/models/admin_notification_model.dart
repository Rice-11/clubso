/// Notification shown in the admin panel, tracked per university and admin.
library;

import 'package:flutter/foundation.dart';

enum AdminNotificationType {
  conflictAlert,
  healthWarning,
  eventPending,
  clubPending,
  contentModeration,
  info,
}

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

  final String id;
  final String univerityId;

  /// Null when the alert goes to all admins at the university.
  final String? adminId;

  final AdminNotificationType type;
  final String title;
  final String body;
  final String? referenceId;
  final String? referenceType;
  final bool isRead;
  final DateTime createdAt;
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
