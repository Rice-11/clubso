import 'package:flutter/foundation.dart';

@immutable
class MomentPhotoModel {
  const MomentPhotoModel({
    required this.id,
    required this.momentBucketId,
    required this.uploadedById,
    required this.photoUrl,
    this.isApproved = false,
    required this.uploadedAt,
    // Joined
    this.uploaderName,
    this.uploaderAvatarUrl,
  });

  final String id;
  final String momentBucketId;
  final String uploadedById;
  final String photoUrl;
  final bool isApproved;
  final DateTime uploadedAt;

  // Joined from profile
  final String? uploaderName;
  final String? uploaderAvatarUrl;

  factory MomentPhotoModel.fromJson(Map<String, dynamic> json) {
    final uploader = json['uploader'] as Map<String, dynamic>?;

    return MomentPhotoModel(
      id: json['id'] as String,
      momentBucketId: json['moment_bucket_id'] as String,
      uploadedById: json['uploaded_by_id'] as String,
      photoUrl: json['photo_url'] as String,
      isApproved: json['is_approved'] as bool? ?? false,
      uploadedAt: DateTime.parse(json['uploaded_at'] as String),
      uploaderName: json['uploader_name'] as String? ??
          uploader?['full_name'] as String?,
      uploaderAvatarUrl: json['uploader_avatar_url'] as String? ??
          uploader?['avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'moment_bucket_id': momentBucketId,
        'uploaded_by_id': uploadedById,
        'photo_url': photoUrl,
        'is_approved': isApproved,
        'uploaded_at': uploadedAt.toIso8601String(),
      };
}

@immutable
class MomentBucketModel {
  const MomentBucketModel({
    required this.id,
    required this.eventId,
    required this.createdById,
    required this.isEnabled,
    required this.createdAt,
    this.photos = const [],
    // Joined from event
    this.eventTitle,
    this.eventEndTime,
    // Joined from club (via event)
    this.clubId,
    this.clubName,
  });

  final String id;
  final String eventId;
  final String createdById;
  final bool isEnabled;
  final DateTime createdAt;
  final List<MomentPhotoModel> photos;

  // Joined from event
  final String? eventTitle;
  final DateTime? eventEndTime;

  // Joined from club
  final String? clubId;
  final String? clubName;

  /// Upload window: enabled AND within 1 week of event end (spec S9).
  bool get isActive {
    if (!isEnabled) return false;
    if (eventEndTime == null) return false;
    final deadline = eventEndTime!.add(const Duration(days: 7));
    return DateTime.now().isBefore(deadline);
  }

  factory MomentBucketModel.fromJson(Map<String, dynamic> json) {
    final event = json['event'] as Map<String, dynamic>?;

    return MomentBucketModel(
      id: json['id'] as String,
      eventId: json['event_id'] as String,
      createdById: json['created_by_id'] as String,
      isEnabled: json['is_enabled'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      photos: (json['photos'] as List<dynamic>?)
              ?.map((e) =>
                  MomentPhotoModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      eventTitle:
          json['event_title'] as String? ?? event?['title'] as String?,
      eventEndTime: json['event_end_time'] != null
          ? DateTime.parse(json['event_end_time'] as String)
          : event?['end_time'] != null
              ? DateTime.parse(event!['end_time'] as String)
              : null,
      clubId: json['club_id'] as String? ?? event?['club_id'] as String?,
      clubName: json['club_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'event_id': eventId,
        'created_by_id': createdById,
        'is_enabled': isEnabled,
        'created_at': createdAt.toIso8601String(),
      };
}
