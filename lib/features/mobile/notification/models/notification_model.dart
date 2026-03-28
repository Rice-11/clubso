import 'package:flutter/foundation.dart';

enum NotificationType {
  eventReminder,
  eventCancelled,
  eventDelayed,
  applicationApproved,
  applicationRejected,
  waitlistPromotion,
  badgeEarned,
  announcementPosted,
  emergencyAlert,
  checkInConfirmed,
  memberSuspended,
  memberBanned,
  leadershipTransferRequested;

  static NotificationType fromString(String value) => switch (value) {
    'event_reminder' => eventReminder,
    'event_cancelled' => eventCancelled,
    'event_delayed' => eventDelayed,
    'application_approved' => applicationApproved,
    'application_rejected' => applicationRejected,
    'waitlist_promotion' => waitlistPromotion,
    'badge_earned' => badgeEarned,
    'announcement_posted' => announcementPosted,
    'emergency_alert' => emergencyAlert,
    'check_in_confirmed' => checkInConfirmed,
    'member_suspended' => memberSuspended,
    'member_banned' => memberBanned,
    'leadership_transfer_requested' => leadershipTransferRequested,
    _ => announcementPosted,
  };

  String get value => switch (this) {
    eventReminder => 'event_reminder',
    eventCancelled => 'event_cancelled',
    eventDelayed => 'event_delayed',
    applicationApproved => 'application_approved',
    applicationRejected => 'application_rejected',
    waitlistPromotion => 'waitlist_promotion',
    badgeEarned => 'badge_earned',
    announcementPosted => 'announcement_posted',
    emergencyAlert => 'emergency_alert',
    checkInConfirmed => 'check_in_confirmed',
    memberSuspended => 'member_suspended',
    memberBanned => 'member_banned',
    leadershipTransferRequested => 'leadership_transfer_requested',
  };
}

@immutable
class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.recipientId,
    required this.type,
    required this.title,
    required this.body,
    this.referenceId,
    this.referenceType,
    this.isRead = false,
    this.readAt,
    required this.createdAt,
  });

  final String id;
  final String recipientId;
  final NotificationType type;
  final String title;
  final String body;

  /// ID of the related entity (event, club, badge, etc.).
  final String? referenceId;

  /// Type of the related entity (e.g. 'event', 'club', 'badge').
  final String? referenceType;

  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as String,
      recipientId: json['recipient_id'] as String,
      type: NotificationType.fromString(json['type'] as String? ?? ''),
      title: json['title'] as String? ?? '',
      body: json['content'] as String? ?? '',
      referenceId: json['reference_id'] as String?,
      referenceType: json['reference_type'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      readAt: json['read_at'] != null
          ? DateTime.parse(json['read_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Parses a joined notification_recipient + notification row.
  ///
  /// The [json] is the recipient row; the nested notification data is in
  /// `json['notification']`. The `id` field is set to the recipient row ID
  /// so that [NotificationRepository.markAsRead] can update the correct row.
  factory NotificationModel.fromRecipientJson(Map<String, dynamic> json) {
    final notif = json['notification'] as Map<String, dynamic>? ?? json;
    return NotificationModel(
      id: json['id'] as String,
      recipientId: json['profile_id'] as String,
      type: NotificationType.fromString(notif['type'] as String? ?? ''),
      title: notif['title'] as String? ?? '',
      body: notif['content'] as String? ?? '',
      referenceId: notif['reference_id'] as String?,
      referenceType: notif['reference_type'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      readAt: json['read_at'] != null
          ? DateTime.parse(json['read_at'] as String)
          : null,
      createdAt: notif['created_at'] != null
          ? DateTime.parse(notif['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'recipient_id': recipientId,
    'type': type.value,
    'title': title,
    'body': body,
    'reference_id': referenceId,
    'reference_type': referenceType,
    'is_read': isRead,
    'read_at': readAt?.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
  };

  NotificationModel copyWith({
    String? id,
    String? recipientId,
    NotificationType? type,
    String? title,
    String? body,
    String? referenceId,
    String? referenceType,
    bool? isRead,
    DateTime? readAt,
    DateTime? createdAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      recipientId: recipientId ?? this.recipientId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      referenceId: referenceId ?? this.referenceId,
      referenceType: referenceType ?? this.referenceType,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
