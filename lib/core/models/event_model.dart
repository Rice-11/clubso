/// Represents a club event and its scheduled venue and time.
library;

class EventModel {
  final String id;

  final String title;

  final String? venueId;

  final String? venueName;

  final String? clubId;

  /// Only filled when the query joins the club table.
  final String? clubName;

  final String? description;

  final DateTime startTime;

  final DateTime endTime;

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

  /// Uses safe defaults because some database columns can be null.
  factory EventModel.fromJson(Map<String, dynamic> json) {
    String? clubName;
    final clubData = json['club'];
    if (clubData is Map<String, dynamic>) {
      clubName = clubData['name'] as String?;
    }

    // Use the event's venue_name first; fall back to the joined venue row.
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

  /// Active events count as booked when checking for room clashes.
  bool get isActive => status != 'cancelled' && status != 'delayed';
}
