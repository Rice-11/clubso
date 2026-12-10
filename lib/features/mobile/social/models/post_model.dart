import 'dart:convert';

import 'package:flutter/foundation.dart';

enum PostAspectRatio {
  square,
  standard,
  wide,
  poster;

  static PostAspectRatio? fromString(String? value) => switch (value) {
    '1:1'   => square,
    '4:3'   => standard,
    '16:10' => wide,
    'A4'    => poster,
    // Support older 9:16 posts as poster size.
    '9:16'  => poster,
    _       => null,
  };

  String get value => switch (this) {
    square   => '1:1',
    standard => '4:3',
    wide     => '16:10',
    poster   => 'A4',
  };

  String get label => switch (this) {
    square   => '1:1',
    standard => '4:3',
    wide     => '16:10',
    poster   => 'A4',
  };

  double get ratio => switch (this) {
    square   => 1.0,
    standard => 4.0 / 3.0,
    wide     => 16.0 / 10.0,
    poster   => 210.0 / 297.0,
  };
}

enum PostType {
  announcement,
  update,
  gallery,
  poll;

  static PostType fromString(String value) => switch (value) {
    'announcement' => announcement,
    'update' => update,
    'gallery' => gallery,
    'poll' => poll,
    _ => update,
  };

  String get value => switch (this) {
    announcement => 'announcement',
    update => 'update',
    gallery => 'gallery',
    poll => 'poll',
  };

  String get displayLabel => switch (this) {
    announcement => 'Announcement',
    update => 'Update',
    gallery => 'Gallery',
    poll => 'Poll',
  };
}

enum PostVisibility {
  public,
  membersOnly;

  static PostVisibility fromString(String value) => switch (value) {
    'public' => public,
    'members_only' => membersOnly,
    _ => public,
  };

  String get value => switch (this) {
    public => 'public',
    membersOnly => 'members_only',
  };
}

/// Tracks whether a post or comment is approved, waiting for review, or hidden.
enum ModerationStatus {
  clean,

  /// Flagged automatically on the device for a human to review.
  flaggedByMl,

  pendingReview,
  reviewedAcceptable,
  reviewedHidden,
  reviewedWarningIssued,
  userSuspendedFromCommenting;

  static ModerationStatus fromString(String value) => switch (value) {
    'approved' ||
    'clean' ||
    'reviewed_acceptable' ||
    'reviewed_warning_issued' => clean,
    'flagged' || 'flagged_by_ml' => flaggedByMl,
    'pending' || 'pending_review' => pendingReview,
    'rejected' ||
    'reviewed_hidden' ||
    'user_suspended_from_commenting' => reviewedHidden,
    _ => clean,
  };

  String get value => switch (this) {
    clean => 'approved',
    flaggedByMl => 'flagged',
    pendingReview => 'pending',
    reviewedAcceptable => 'approved',
    reviewedHidden => 'rejected',
    reviewedWarningIssued => 'flagged',
    userSuspendedFromCommenting => 'rejected',
  };

  bool get isVisible =>
      this == clean ||
      this == reviewedAcceptable ||
      this == reviewedWarningIssued;

  bool get isHidden =>
      this == reviewedHidden || this == userSuspendedFromCommenting;

  bool get needsReview => this == flaggedByMl || this == pendingReview;
}

@immutable
class PollOption {
  const PollOption({required this.text, this.votes = 0});

  final String text;
  final int votes;

  factory PollOption.fromJson(Map<String, dynamic> json) => PollOption(
    text: json['text'] as String? ?? '',
    votes: json['votes'] as int? ?? 0,
  );

  Map<String, dynamic> toJson() => {'text': text, 'votes': votes};
}

class PostModel {
  const PostModel({
    required this.id,
    this.clubId,
    required this.postedById,
    required this.postType,
    required this.caption,
    this.imageUrl,
    this.galleryUrls = const [],
    this.pollOptions = const [],
    this.visibility = PostVisibility.public,
    this.moderationStatus = ModerationStatus.clean,
    this.isPinned = false,
    this.pinnedUntil,
    this.likeCount = 0,
    this.commentCount = 0,
    required this.createdAt,
    this.updatedAt,
    this.clubName,
    this.clubLogoUrl,
    this.posterName,
    this.posterAvatarUrl,
    this.eventId,
    this.linkedEventTitle,
    this.linkedEventStartTime,
    this.linkedEventDelayMinutes,
    this.aspectRatio,
  });

  final String id;

  /// Null when an admin posts a university-wide announcement.
  final String? clubId;
  final String postedById;
  final PostType postType;
  final String caption;
  final String? imageUrl;
  final List<String> galleryUrls;
  final List<PollOption> pollOptions;
  final PostVisibility visibility;
  final ModerationStatus moderationStatus;
  final bool isPinned;
  final DateTime? pinnedUntil;
  final int likeCount;
  final int commentCount;
  final DateTime createdAt;
  final DateTime? updatedAt;

  final String? clubName;
  final String? clubLogoUrl;
  final String? posterName;
  final String? posterAvatarUrl;

  final String? eventId;
  final String? linkedEventTitle;
  final DateTime? linkedEventStartTime;
  final int? linkedEventDelayMinutes;

  /// Optional image shape; if null, falls back to the old fixed 200px height.
  final PostAspectRatio? aspectRatio;

  DateTime? get linkedEventEffectiveStartTime {
    if (linkedEventStartTime == null) return null;
    final delay = linkedEventDelayMinutes ?? 0;
    return delay > 0
        ? linkedEventStartTime!.add(Duration(minutes: delay))
        : linkedEventStartTime;
  }

  bool get isVisible => moderationStatus.isVisible;

  bool get isUniversityAnnouncement => clubId == null || clubId!.isEmpty;

  factory PostModel.fromJson(Map<String, dynamic> json) {
    final club = json['club'] as Map<String, dynamic>?;
    final author = json['author'] as Map<String, dynamic>?;

    final postType = PostType.fromString(
      json['post_type'] as String? ?? 'update',
    );

    final rawContent = json['content'] as String?;
    List<String> galleryUrls = const [];
    List<PollOption> pollOptions = const [];
    PostAspectRatio? aspectRatio;
    if (rawContent != null && rawContent.isNotEmpty) {
      try {
        final parsed = jsonDecode(rawContent);
        if (parsed is Map<String, dynamic>) {
          if (postType == PostType.gallery && parsed['images'] is List) {
            galleryUrls = (parsed['images'] as List).cast<String>();
          }
          if (postType == PostType.poll && parsed['options'] is List) {
            pollOptions = (parsed['options'] as List)
                .map((e) => PollOption.fromJson(e as Map<String, dynamic>))
                .toList();
          }
          aspectRatio = PostAspectRatio.fromString(
            parsed['aspect_ratio'] as String?,
          );
        }
      } catch (_) {
        // Plain text content isn't JSON, so ignore parse errors.
      }
    }

    return PostModel(
      id: json['id'] as String,
      clubId: json['club_id'] as String?,
      // Read current database column names first, then fall back to older names.
      postedById:
          json['posts_by_id'] as String? ??
          json['posted_by_id'] as String? ??
          '',
      postType: postType,
      caption: json['title'] as String? ?? json['caption'] as String? ?? '',
      imageUrl:
          json['post_image_url'] as String? ?? json['image_url'] as String?,
      galleryUrls: galleryUrls,
      pollOptions: pollOptions,
      visibility: (json['is_private'] as bool? ?? false)
          ? PostVisibility.membersOnly
          : PostVisibility.fromString(
              json['visibility'] as String? ?? 'public',
            ),
      moderationStatus: ModerationStatus.fromString(
        json['moderation_status'] as String? ?? 'approved',
      ),
      // Admins pin announcements with is_sticky; clubs use is_pinned.
      isPinned: (json['is_pinned'] as bool? ?? false) ||
          (json['is_sticky'] as bool? ?? false),
      pinnedUntil: null,
      likeCount: json['like_count'] as int? ?? 0,
      commentCount: _parseCommentCount(json),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: null,
      clubName: json['club_name'] as String? ?? club?['name'] as String?,
      clubLogoUrl:
          json['club_logo_url'] as String? ?? club?['logo_url'] as String?,
      posterName:
          json['poster_name'] as String? ?? author?['full_name'] as String?,
      posterAvatarUrl:
          json['poster_avatar_url'] as String? ??
          author?['avatar_url'] as String?,
      eventId: json['event_id'] as String?,
      linkedEventTitle: (json['event'] as Map<String, dynamic>?)?['title'] as String?,
      linkedEventStartTime: (() {
        final raw = (json['event'] as Map<String, dynamic>?)?['start_time'];
        return raw != null ? DateTime.parse(raw as String) : null;
      })(),
      linkedEventDelayMinutes: (json['event'] as Map<String, dynamic>?)?['delay_minutes'] as int?,
      aspectRatio: aspectRatio,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'club_id': clubId,
    'posted_by_id': postedById,
    'post_type': postType.value,
    'caption': caption,
    'image_url': imageUrl,
    'visibility': visibility.value,
    'moderation_status': moderationStatus.value,
    'is_pinned': isPinned,
    'pinned_until': pinnedUntil?.toIso8601String(),
    'like_count': likeCount,
    'comment_count': commentCount,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
    'event_id': eventId,
  };

  PostModel copyWith({
    String? id,
    String? clubId,
    String? postedById,
    PostType? postType,
    String? caption,
    String? imageUrl,
    List<String>? galleryUrls,
    List<PollOption>? pollOptions,
    PostVisibility? visibility,
    ModerationStatus? moderationStatus,
    bool? isPinned,
    DateTime? pinnedUntil,
    int? likeCount,
    int? commentCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? clubName,
    String? clubLogoUrl,
    String? posterName,
    String? posterAvatarUrl,
    String? eventId,
    String? linkedEventTitle,
    DateTime? linkedEventStartTime,
    int? linkedEventDelayMinutes,
    PostAspectRatio? aspectRatio,
  }) {
    return PostModel(
      id: id ?? this.id,
      clubId: clubId ?? this.clubId,
      postedById: postedById ?? this.postedById,
      postType: postType ?? this.postType,
      caption: caption ?? this.caption,
      imageUrl: imageUrl ?? this.imageUrl,
      galleryUrls: galleryUrls ?? this.galleryUrls,
      pollOptions: pollOptions ?? this.pollOptions,
      visibility: visibility ?? this.visibility,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      isPinned: isPinned ?? this.isPinned,
      pinnedUntil: pinnedUntil ?? this.pinnedUntil,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      clubName: clubName ?? this.clubName,
      clubLogoUrl: clubLogoUrl ?? this.clubLogoUrl,
      posterName: posterName ?? this.posterName,
      posterAvatarUrl: posterAvatarUrl ?? this.posterAvatarUrl,
      eventId: eventId ?? this.eventId,
      linkedEventTitle: linkedEventTitle ?? this.linkedEventTitle,
      linkedEventStartTime: linkedEventStartTime ?? this.linkedEventStartTime,
      linkedEventDelayMinutes: linkedEventDelayMinutes ?? this.linkedEventDelayMinutes,
      aspectRatio: aspectRatio ?? this.aspectRatio,
    );
  }

  // Supabase returns embedded comment counts as [{"count": n}].
  static int _parseCommentCount(Map<String, dynamic> json) {
    final comments = json['post_comments'];
    if (comments is List && comments.isNotEmpty) {
      final first = comments.first;
      if (first is Map<String, dynamic>) {
        return first['count'] as int? ?? 0;
      }
    }
    return 0;
  }
}
