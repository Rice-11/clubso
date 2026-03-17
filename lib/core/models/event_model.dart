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

    return EventModel(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? 'Untitled Event',
      venueId: json['venue_id'] as String?,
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
      'club_id': clubId,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'status': status,
    };
  }

  /// Check if event should be considered for conflict checking.
  /// Active events are those not cancelled or rejected.
  bool get isActive => status != 'cancelled' && status != 'delayed';
}
