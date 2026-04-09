/// Event model for CLUBSO.
///
/// Maps to the `event` table in Supabase.
/// Used by the Conflict Engine for venue scheduling.
library;

/// Event model with venue conflict support.
///
/// Usage:
/// ```dart
/// final event = EventModel.fromJson(data);
/// if (event.isActive) {
///   // Include in conflict checking
/// }
/// ```
class EventModel {
  /// Unique event ID.
  final String id;

  /// Event title.
  final String title;

  /// Venue ID for conflict detection (nullable if no venue assigned).
  final String? venueId;

  /// Human-readable venue name (from event.venue_name or joined venues table).
  final String? venueName;

  /// Club ID for club-event association.
  final String? clubId;

  /// Club name — populated when the query joins club!club_id(name).
  final String? clubName;

  /// Event description.
  final String? description;

  /// Event start time.
  final DateTime startTime;

  /// Event end time.
  final DateTime endTime;

  /// Event status: 'draft', 'pending_approval', 'approved', 'published',
  /// 'delayed', 'cancelled', 'completed', 'rejected'.
  final String status;

  EventModel({
    required this.id,
    required this.title,
    this.venueId,
    this.venueName,
    this.clubId,
    this.clubName,
    this.description,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  /// Create EventModel from JSON map.
  ///
  /// All fields use defensive null handling because the Supabase schema
  /// may contain NULL values for columns the app treats as required.
  ///
  /// Supports the PostgREST nested join for club name:
  /// ```dart
  /// SupabaseService.from(Tables.event).select('*, club!club_id(name)')
  /// ```
  factory EventModel.fromJson(Map<String, dynamic> json) {
    // Extract club name from the optional nested Supabase join result.
    String? clubName;
    final clubData = json['club'];
    if (clubData is Map<String, dynamic>) {
      clubName = clubData['name'] as String?;
    }

    // Prefer event.venue_name when present; otherwise use joined venues data.
    String? venueName = (json['venue_name'] as String?)?.trim();
    final venueData = json['venue'];
    if ((venueName == null || venueName.isEmpty) &&
        venueData is Map<String, dynamic>) {
      final name = (venueData['name'] as String?)?.trim();
      final building = (venueData['building'] as String?)?.trim();
      if (name != null && name.isNotEmpty) {
        venueName = (building != null && building.isNotEmpty)
            ? '$name ($building)'
            : name;
      }
    }

    return EventModel(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? 'Untitled Event',
      venueId: json['venue_id'] as String?,
      venueName: venueName,
      clubId: json['club_id'] as String?,
      clubName: clubName,
      description: json['description'] as String?,
      startTime: json['start_time'] != null
          ? DateTime.parse(json['start_time'] as String)
          : DateTime.now(),
      endTime: json['end_time'] != null
          ? DateTime.parse(json['end_time'] as String)
          : DateTime.now(),
      status: (json['status'] as String?) ?? 'pending_approval',
    );
  }

  /// Convert EventModel to JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'venue_id': venueId,
      'venue_name': venueName,
      'club_id': clubId,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'status': status,
    };
  }

  EventModel copyWith({
    String? id,
    String? title,
    String? venueId,
    String? venueName,
    String? clubId,
    String? clubName,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    String? status,
  }) {
    return EventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      venueId: venueId ?? this.venueId,
      venueName: venueName ?? this.venueName,
      clubId: clubId ?? this.clubId,
      clubName: clubName ?? this.clubName,
      description: description ?? this.description,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
    );
  }

  /// Check if event should be considered for conflict checking.
  /// Active events are those not cancelled or rejected.
  bool get isActive => status != 'cancelled' && status != 'delayed';
}
