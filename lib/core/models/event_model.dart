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

  /// Event start time.
  final DateTime startTime;

  /// Event end time.
  final DateTime endTime;

  /// Event status: 'approved', 'pending', 'cancelled', 'rejected'.
  final String status;

  EventModel({
    required this.id,
    required this.title,
    this.venueId,
    this.clubId,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  /// Create EventModel from JSON map.
  ///
  /// All fields use defensive null handling because the Supabase schema
  /// may contain NULL values for columns the app treats as required.
  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? 'Untitled Event',
      venueId: json['venue_id'] as String?,
      clubId: json['club_id'] as String?,
      startTime: json['start_time'] != null
          ? DateTime.parse(json['start_time'] as String)
          : DateTime.now(),
      endTime: json['end_time'] != null
          ? DateTime.parse(json['end_time'] as String)
          : DateTime.now(),
      status: (json['status'] as String?) ?? 'pending',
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
  bool get isActive => status != 'cancelled' && status != 'rejected';
}
