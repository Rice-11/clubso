import 'package:flutter/foundation.dart';

import 'event_model.dart';

enum RegistrationStatus {
  registered,
  waitlisted,
  cancelled,
  attended,

  /// Marked after the event ends for people who registered but never checked in.
  missing;

  static RegistrationStatus fromString(String value) => switch (value) {
    'registered' => registered,
    'waitlisted' => waitlisted,
    'cancelled' => cancelled,
    'attended' => attended,
    'missing' => missing,
    _ => registered,
  };

  String get value => switch (this) {
    registered => 'registered',
    waitlisted => 'waitlisted',
    cancelled => 'cancelled',
    attended => 'attended',
    missing => 'missing',
  };

  String get displayLabel => switch (this) {
    registered => 'Registered',
    waitlisted => 'Waitlisted',
    cancelled => 'Cancelled',
    attended => 'Attended',
    missing => 'Missed',
  };

  bool get isActive => this == registered || this == waitlisted;
}

@immutable
class EventRegistrationModel {
  const EventRegistrationModel({
    required this.id,
    required this.eventId,
    required this.profileId,
    required this.status,
    required this.registeredAt,
    this.checkedInAt,
    this.waitlistPosition,
    this.eventTitle,
    this.eventStartTime,
    this.eventEndTime,
    this.eventImageUrl,
    this.eventType,
    this.eventStatus,
    this.eventVenueName,
    this.eventIsOnline,
    this.clubName,
    this.clubLogoUrl,
    this.studentName,
    this.studentAvatarUrl,
    this.studentEmail,
    this.studentId,
    this.isDisputed = false,
    this.disputeReason,
    this.disputedAt,
    this.disputeResolvedAt,
  });

  final String id;
  final String eventId;

  final String profileId;

  final RegistrationStatus status;
  final DateTime registeredAt;
  final DateTime? checkedInAt;

  final int? waitlistPosition;

  final bool isDisputed;
  final String? disputeReason;
  final DateTime? disputedAt;

  final DateTime? disputeResolvedAt;

  bool get isDisputePending => isDisputed && disputeResolvedAt == null;

  bool get isDisputeResolved => isDisputed && disputeResolvedAt != null;

  final String? eventTitle;
  final DateTime? eventStartTime;
  final DateTime? eventEndTime;
  final String? eventImageUrl;
  final String? eventType;
  final EventStatus? eventStatus;
  final String? eventVenueName;
  final bool? eventIsOnline;

  final String? clubName;
  final String? clubLogoUrl;

  final String? studentName;
  final String? studentAvatarUrl;
  final String? studentEmail;
  final String? studentId;

  bool get hasCheckedIn => checkedInAt != null;

  bool get isEventOngoing {
    if (eventStartTime == null || eventEndTime == null) return false;
    final now = DateTime.now();
    return now.isAfter(eventStartTime!) && now.isBefore(eventEndTime!);
  }

  bool get isEventUpcoming {
    if (eventStartTime == null) return false;
    return DateTime.now().isBefore(eventStartTime!);
  }

  factory EventRegistrationModel.fromJson(Map<String, dynamic> json) {
    final event = json['event'] as Map<String, dynamic>?;
    final profile = json['profile'] as Map<String, dynamic>?;
    final studentRow = json['student'] as Map<String, dynamic>?;

    final club = event?['club'] as Map<String, dynamic>?;

    return EventRegistrationModel(
      id: json['id'] as String,
      eventId: json['event_id'] as String,
      profileId: json['profile_id'] as String,
      status: RegistrationStatus.fromString(
        json['status'] as String? ?? 'registered',
      ),
      registeredAt: DateTime.parse(json['registered_at'] as String),
      checkedInAt: json['checked_in_at'] != null
          ? DateTime.parse(json['checked_in_at'] as String)
          : null,
      waitlistPosition: json['waitlist_position'] as int?,
      eventTitle: json['event_title'] as String? ?? event?['title'] as String?,
      eventStartTime: json['event_start_time'] != null
          ? DateTime.parse(json['event_start_time'] as String)
          : event?['start_time'] != null
          ? DateTime.parse(event!['start_time'] as String)
          : null,
      eventEndTime: json['event_end_time'] != null
          ? DateTime.parse(json['event_end_time'] as String)
          : event?['end_time'] != null
          ? DateTime.parse(event!['end_time'] as String)
          : null,
      eventImageUrl:
          json['event_image_url'] as String? ?? event?['image_url'] as String?,
      eventType:
          json['event_type'] as String? ?? event?['event_type'] as String?,
      eventStatus: event?['status'] != null
          ? EventStatus.fromString(event!['status'] as String)
          : null,
      eventVenueName: event?['venue_name'] as String?,
      eventIsOnline: event?['is_online'] as bool?,
      clubName: json['club_name'] as String? ?? club?['name'] as String?,
      clubLogoUrl:
          json['club_logo_url'] as String? ?? club?['logo_url'] as String?,
      studentName:
          json['student_name'] as String? ?? profile?['full_name'] as String?,
      studentAvatarUrl:
          json['student_avatar_url'] as String? ??
          profile?['avatar_url'] as String?,
      studentEmail:
          json['student_email'] as String? ?? profile?['email'] as String?,
      // Display student ID like "24WMR10907" from the student table.
      studentId:
          studentRow?['student_id_number'] as String? ??
          json['student_id_number'] as String?,
      isDisputed: json['is_disputed'] as bool? ?? false,
      disputeReason: json['dispute_reason'] as String?,
      disputedAt: json['disputed_at'] != null
          ? DateTime.parse(json['disputed_at'] as String)
          : null,
      disputeResolvedAt: json['dispute_resolved_at'] != null
          ? DateTime.parse(json['dispute_resolved_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'event_id': eventId,
    'profile_id': profileId,
    'status': status.value,
    'registered_at': registeredAt.toIso8601String(),
    'checked_in_at': checkedInAt?.toIso8601String(),
    'waitlist_position': waitlistPosition,
  };

  EventRegistrationModel copyWith({
    String? id,
    String? eventId,
    String? profileId,
    RegistrationStatus? status,
    DateTime? registeredAt,
    DateTime? checkedInAt,
    int? waitlistPosition,
    String? eventTitle,
    DateTime? eventStartTime,
    DateTime? eventEndTime,
    String? eventImageUrl,
    String? eventType,
    EventStatus? eventStatus,
    String? eventVenueName,
    bool? eventIsOnline,
    String? clubName,
    String? clubLogoUrl,
    String? studentName,
    String? studentAvatarUrl,
    String? studentEmail,
    String? studentId,
    bool? isDisputed,
    String? disputeReason,
    DateTime? disputedAt,
    DateTime? disputeResolvedAt,
  }) {
    return EventRegistrationModel(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      profileId: profileId ?? this.profileId,
      status: status ?? this.status,
      registeredAt: registeredAt ?? this.registeredAt,
      checkedInAt: checkedInAt ?? this.checkedInAt,
      waitlistPosition: waitlistPosition ?? this.waitlistPosition,
      eventTitle: eventTitle ?? this.eventTitle,
      eventStartTime: eventStartTime ?? this.eventStartTime,
      eventEndTime: eventEndTime ?? this.eventEndTime,
      eventImageUrl: eventImageUrl ?? this.eventImageUrl,
      eventType: eventType ?? this.eventType,
      eventStatus: eventStatus ?? this.eventStatus,
      eventVenueName: eventVenueName ?? this.eventVenueName,
      eventIsOnline: eventIsOnline ?? this.eventIsOnline,
      clubName: clubName ?? this.clubName,
      clubLogoUrl: clubLogoUrl ?? this.clubLogoUrl,
      studentName: studentName ?? this.studentName,
      studentAvatarUrl: studentAvatarUrl ?? this.studentAvatarUrl,
      studentEmail: studentEmail ?? this.studentEmail,
      studentId: studentId ?? this.studentId,
      isDisputed: isDisputed ?? this.isDisputed,
      disputeReason: disputeReason ?? this.disputeReason,
      disputedAt: disputedAt ?? this.disputedAt,
      disputeResolvedAt: disputeResolvedAt ?? this.disputeResolvedAt,
    );
  }
}
