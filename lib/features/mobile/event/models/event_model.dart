import 'package:flutter/foundation.dart';

/// Full event lifecycle per spec:
/// draft → pendingApproval → approved → published → [delayed] → completed
///                                                             → cancelled
enum EventStatus {
  draft,
  pendingApproval,
  approved,
  published,
  delayed,
  cancelled,
  completed,
  rejected;

  static EventStatus fromString(String value) => switch (value) {
    'draft' => draft,
    'pending_approval' => pendingApproval,
    'approved' => approved,
    'published' => published,
    'delayed' => delayed,
    'cancelled' => cancelled,
    'completed' => completed,
    'rejected' => rejected,
    _ => draft,
  };

  String get value => switch (this) {
    draft => 'draft',
    pendingApproval => 'pending_approval',
    approved => 'approved',
    published => 'published',
    delayed => 'delayed',
    cancelled => 'cancelled',
    completed => 'completed',
    rejected => 'rejected',
  };

  String get displayLabel => switch (this) {
    draft => 'Draft',
    pendingApproval => 'Pending Approval',
    approved => 'Approved',
    published => 'Published',
    delayed => 'Delayed',
    cancelled => 'Cancelled',
    completed => 'Completed',
    rejected => 'Rejected',
  };

  bool get isVisible =>
      this == published || this == delayed || this == completed;

  bool get isUpcoming => this == published || this == approved;
  bool get isEditable => this == draft || this == rejected;
  bool get canSubmitForApproval => this == draft;
  bool get canPublish => this == approved;

  /// Whether a leader can delay or cancel this event.
  /// Covers approved, published, delayed, and pending_approval states — any
  /// state where the event is not yet closed or still under admin review.
  bool get canLeaderModify =>
      this == approved ||
      this == published ||
      this == delayed ||
      this == pendingApproval;

  /// Whether this status belongs to the "Accepted" section of Event Management.
  bool get isAccepted =>
      this == approved || this == published || this == delayed;

  /// Whether this status belongs to the "Closed" history section.
  bool get isClosed =>
      this == rejected || this == cancelled || this == completed;
}

/// Event type determines check-in method.
/// event → QR code check-in
/// volunteer → manual attendance marking by leader
enum EventType {
  event,
  volunteer;

  static EventType fromString(String value) => switch (value) {
    'event' => event,
    'volunteer' => volunteer,
    _ => event,
  };

  String get value => switch (this) {
    event => 'event',
    volunteer => 'volunteer',
  };

  String get displayLabel => switch (this) {
    event => 'Event',
    volunteer => 'Volunteer',
  };
}

/// Runtime timing phase used by UI labels for active events.
enum EventRuntimePhase { onSchedule, ongoing, finished }

@immutable
class EventModel {
  const EventModel({
    required this.id,
    this.clubId,
    required this.universityId,
    required this.createdById,
    required this.title,
    required this.description,
    required this.status,
    required this.eventType,
    required this.startTime,
    required this.endTime,
    this.venueId,
    this.venueName,
    this.venueAddress,
    this.isOnline = false,
    this.onlineLink,
    required this.capacity,
    this.registeredCount = 0,
    this.waitlistSize = 0,
    this.requiresCheckIn = true,
    this.checkInWindowMins = 30,
    this.imageUrl,
    this.categoryId,
    this.categoryName,
    this.agenda,
    this.delayMinutes,
    this.delayReason,
    this.registrationDeadline,
    required this.createdAt,
    this.updatedAt,
    // Joined fields
    this.clubName,
    this.clubLogoUrl,
    this.createdByName,
  });

  final String id;
  final String? clubId;
  final String universityId;

  /// Profile ID of the event creator.
  final String createdById;

  final String title;
  final String description;
  final EventStatus status;
  final EventType eventType;
  final DateTime startTime;
  final DateTime endTime;

  // Venue
  final String? venueId;
  final String? venueName;
  final String? venueAddress;
  final bool isOnline;
  final String? onlineLink;

  // Registration
  final int capacity;
  final int registeredCount;
  final int waitlistSize;

  // Check-in (QR / volunteer)
  final bool requiresCheckIn;

  /// Minutes before/after start time within which check-in is valid.
  final int checkInWindowMins;

  final String? imageUrl;
  final String? categoryId;
  final String? categoryName;

  /// Free-text agenda — newline-separated items like "0:00-0:10 - Ice Breaking".
  final String? agenda;

  // Delay info
  final int? delayMinutes;
  final String? delayReason;

  /// Optional cutoff for new registrations and waitlist joins.
  /// When null the cutoff is implicitly [startTime].
  final DateTime? registrationDeadline;

  final DateTime createdAt;
  final DateTime? updatedAt;

  // Joined
  final String? clubName;
  final String? clubLogoUrl;
  final String? createdByName;

  /// True if this is a university-wide event (not tied to any club).
  bool get isUniversityEvent => clubId == null;

  int get availableSpots => (capacity - registeredCount).clamp(0, capacity);
  bool get isFull => registeredCount >= capacity;
  bool get hasWaitlist => waitlistSize > 0;

  /// True when a leader has declared a delay and it is pending admin re-approval.
  bool get isDelayResubmission =>
      status == EventStatus.pendingApproval && delayMinutes != null;

  /// True when the event is accepted/live but carries delay info.
  bool get isEffectivelyDelayed => delayMinutes != null && status.isAccepted;

  bool get _shouldApplyLegacyDelayOffset =>
      delayMinutes != null &&
      status.isAccepted &&
      status != EventStatus.delayed;

  /// Actual start time after any confirmed delay is applied.
  DateTime get effectiveStartTime => _shouldApplyLegacyDelayOffset
      ? startTime.add(Duration(minutes: delayMinutes!))
      : startTime;

  /// Actual end time after any confirmed delay is applied.
  DateTime get effectiveEndTime => _shouldApplyLegacyDelayOffset
      ? endTime.add(Duration(minutes: delayMinutes!))
      : endTime;

  bool get hasStarted => !DateTime.now().isBefore(effectiveStartTime);
  bool get hasEnded => !DateTime.now().isBefore(effectiveEndTime);

  EventRuntimePhase runtimePhaseAt(DateTime timestamp) {
    final now = timestamp.toUtc();
    final start = effectiveStartTime.toUtc();
    final end = effectiveEndTime.toUtc();
    if (now.isBefore(start)) return EventRuntimePhase.onSchedule;
    if (now.isBefore(end)) return EventRuntimePhase.ongoing;
    return EventRuntimePhase.finished;
  }

  EventRuntimePhase get runtimePhase => runtimePhaseAt(DateTime.now());

  /// The cutoff after which no new registrations or waitlist joins are allowed.
  /// Defaults to [startTime] when [registrationDeadline] is not set.
  DateTime get effectiveDeadline => registrationDeadline ?? startTime;

  /// True while the registration window is still open.
  bool get isRegistrationOpen => DateTime.now().isBefore(effectiveDeadline);

  /// True while the event is currently running.
  bool get isOngoing =>
      runtimePhase == EventRuntimePhase.ongoing &&
      (status == EventStatus.published || status == EventStatus.delayed);

  bool get isFinished => runtimePhase == EventRuntimePhase.finished;

  /// True if current time is within the check-in window.
  ///
  /// Check-in opens [checkInWindowMins] before the effective start and closes
  /// exactly at the effective end — no post-event grace period, per spec.
  bool get isWithinCheckInWindow {
    final now = DateTime.now();
    final windowStart = effectiveStartTime.subtract(
      Duration(minutes: checkInWindowMins),
    );
    return now.isAfter(windowStart) && now.isBefore(effectiveEndTime);
  }

  factory EventModel.fromJson(Map<String, dynamic> json) {
    final club = json['club'] as Map<String, dynamic>?;
    final creator = json['creator'] as Map<String, dynamic>?;

    return EventModel(
      id: json['id'] as String,
      clubId: json['club_id'] as String?,
      universityId: json['university_id'] as String,
      createdById: json['created_by_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      status: EventStatus.fromString(json['status'] as String? ?? 'draft'),
      eventType: EventType.fromString(json['event_type'] as String? ?? 'event'),
      startTime: DateTime.parse(json['start_time'] as String),
      endTime: DateTime.parse(json['end_time'] as String),
      venueId: json['venue_id'] as String?,
      venueName: json['venue_name'] as String?,
      venueAddress: json['venue_address'] as String?,
      isOnline: json['is_online'] as bool? ?? false,
      onlineLink: json['online_link'] as String?,
      capacity: json['capacity'] as int? ?? 0,
      registeredCount: json['registered_count'] as int? ?? 0,
      waitlistSize: json['waitlist_size'] as int? ?? 0,
      requiresCheckIn: json['requires_check_in'] as bool? ?? true,
      checkInWindowMins: json['check_in_window_mins'] as int? ?? 30,
      imageUrl: json['image_url'] as String?,
      categoryId: json['category_id'] as String?,
      categoryName: json['category_name'] as String?,
      agenda: json['agenda'] as String?,
      delayMinutes: json['delay_minutes'] as int?,
      delayReason: json['delay_reason'] as String?,
      registrationDeadline: json['registration_deadline'] != null
          ? DateTime.parse(json['registration_deadline'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      clubName: json['club_name'] as String? ?? club?['name'] as String?,
      clubLogoUrl:
          json['club_logo_url'] as String? ?? club?['logo_url'] as String?,
      createdByName:
          json['created_by_name'] as String? ??
          creator?['full_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    if (clubId != null) 'club_id': clubId,
    'university_id': universityId,
    'created_by_id': createdById,
    'title': title,
    'description': description,
    'status': status.value,
    'event_type': eventType.value,
    'start_time': startTime.toIso8601String(),
    'end_time': endTime.toIso8601String(),
    'venue_id': venueId,
    'venue_name': venueName,
    'venue_address': venueAddress,
    'is_online': isOnline,
    'online_link': onlineLink,
    'capacity': capacity,
    'registered_count': registeredCount,
    'waitlist_size': waitlistSize,
    'requires_check_in': requiresCheckIn,
    'check_in_window_mins': checkInWindowMins,
    'image_url': imageUrl,
    'category_id': categoryId,
    'agenda': agenda,
    'delay_minutes': delayMinutes,
    'delay_reason': delayReason,
    if (registrationDeadline != null)
      'registration_deadline': registrationDeadline!.toUtc().toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  EventModel copyWith({
    String? id,
    String? clubId,
    String? universityId,
    String? createdById,
    String? title,
    String? description,
    EventStatus? status,
    EventType? eventType,
    DateTime? startTime,
    DateTime? endTime,
    String? venueId,
    String? venueName,
    String? venueAddress,
    bool? isOnline,
    String? onlineLink,
    int? capacity,
    int? registeredCount,
    int? waitlistSize,
    bool? requiresCheckIn,
    int? checkInWindowMins,
    String? imageUrl,
    String? categoryId,
    String? categoryName,
    String? agenda,
    bool clearAgenda = false,
    int? delayMinutes,
    String? delayReason,
    DateTime? registrationDeadline,
    bool clearDeadline = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? clubName,
    String? clubLogoUrl,
    String? createdByName,
  }) {
    return EventModel(
      id: id ?? this.id,
      clubId: clubId ?? this.clubId,
      universityId: universityId ?? this.universityId,
      createdById: createdById ?? this.createdById,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      eventType: eventType ?? this.eventType,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      venueId: venueId ?? this.venueId,
      venueName: venueName ?? this.venueName,
      venueAddress: venueAddress ?? this.venueAddress,
      isOnline: isOnline ?? this.isOnline,
      onlineLink: onlineLink ?? this.onlineLink,
      capacity: capacity ?? this.capacity,
      registeredCount: registeredCount ?? this.registeredCount,
      waitlistSize: waitlistSize ?? this.waitlistSize,
      requiresCheckIn: requiresCheckIn ?? this.requiresCheckIn,
      checkInWindowMins: checkInWindowMins ?? this.checkInWindowMins,
      imageUrl: imageUrl ?? this.imageUrl,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      agenda: clearAgenda ? null : (agenda ?? this.agenda),
      delayMinutes: delayMinutes ?? this.delayMinutes,
      delayReason: delayReason ?? this.delayReason,
      registrationDeadline: clearDeadline
          ? null
          : (registrationDeadline ?? this.registrationDeadline),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      clubName: clubName ?? this.clubName,
      clubLogoUrl: clubLogoUrl ?? this.clubLogoUrl,
      createdByName: createdByName ?? this.createdByName,
    );
  }
}
