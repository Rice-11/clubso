import 'package:flutter/foundation.dart';

enum BadgeCategory {
  // Original app-defined categories
  eventAttendance,
  committeeService,
  clubAchievement,
  systemMilestone,
  // Seed-data / DB categories
  leadership,
  membership,
  academic,
  artsAndCulture,
  sports,
  volunteering,
  religious,
  specialInterest,
  uniformBodies,
  events,
  milestone;

  static BadgeCategory fromString(String value) {
    final v = value.toLowerCase().trim();
    return switch (v) {
      'event_attendance' => eventAttendance,
      'committee_service' => committeeService,
      'club_achievement' => clubAchievement,
      'system_milestone' => systemMilestone,
      'leadership' => leadership,
      'membership' => membership,
      'academic' => academic,
      'arts & culture' ||
      'arts_and_culture' ||
      'arts_&_culture' => artsAndCulture,
      'sports' => sports,
      'volunteering' => volunteering,
      'religious' => religious,
      'special interest' || 'special_interest' => specialInterest,
      'uniform bodies' || 'uniform_bodies' => uniformBodies,
      'events' => events,
      'milestone' => milestone,
      _ => systemMilestone,
    };
  }

  String get value => switch (this) {
    eventAttendance => 'event_attendance',
    committeeService => 'committee_service',
    clubAchievement => 'club_achievement',
    systemMilestone => 'system_milestone',
    leadership => 'leadership',
    membership => 'membership',
    academic => 'academic',
    artsAndCulture => 'arts_and_culture',
    sports => 'sports',
    volunteering => 'volunteering',
    religious => 'religious',
    specialInterest => 'special_interest',
    uniformBodies => 'uniform_bodies',
    events => 'events',
    milestone => 'milestone',
  };

  String get displayLabel => switch (this) {
    eventAttendance => 'Event Attendance',
    committeeService => 'Committee Service',
    clubAchievement => 'Club Achievement',
    systemMilestone => 'Milestone',
    leadership => 'Leadership',
    membership => 'Membership',
    academic => 'Academic',
    artsAndCulture => 'Arts & Culture',
    sports => 'Sports',
    volunteering => 'Volunteering',
    religious => 'Religious',
    specialInterest => 'Special Interest',
    uniformBodies => 'Uniform Bodies',
    events => 'Events',
    milestone => 'Milestone',
  };

  String get emoji => switch (this) {
    eventAttendance => '📅',
    committeeService => '🛡️',
    clubAchievement => '⭐',
    systemMilestone => '🏅',
    leadership => '👑',
    membership => '🎓',
    academic => '📚',
    artsAndCulture => '🎭',
    sports => '🏃',
    volunteering => '🤝',
    religious => '🕊️',
    specialInterest => '💡',
    uniformBodies => '🎖️',
    events => '🎪',
    milestone => '🏆',
  };
}

enum BadgeRarity {
  common,
  rare,
  epic,
  legendary;

  static BadgeRarity fromString(String? value) =>
      switch (value?.toLowerCase()) {
        'common' => common,
        'rare' => rare,
        'epic' => epic,
        'legendary' => legendary,
        _ => common,
      };

  String get label => switch (this) {
    common => 'Common',
    rare => 'Rare',
    epic => 'Epic',
    legendary => 'Legendary',
  };
}

@immutable
class BadgeModel {
  const BadgeModel({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.iconUrl,
    this.criteria,
    required this.createdAt,
    this.isStackable = false,
  });

  final String id;
  final String name;
  final String description;
  final BadgeCategory category;
  final String? iconUrl;
  final String? criteria;
  final DateTime createdAt;
  final bool isStackable;

  factory BadgeModel.fromJson(Map<String, dynamic> json) {
    return BadgeModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      category: BadgeCategory.fromString(json['category'] as String? ?? ''),
      iconUrl: json['icon_url'] as String?,
      criteria: json['criteria'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      isStackable: json['is_stackable'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'category': category.value,
    'icon_url': iconUrl,
    'criteria': criteria,
    'created_at': createdAt.toIso8601String(),
    'is_stackable': isStackable,
  };
}

@immutable
class EarnedBadgeModel {
  const EarnedBadgeModel({
    required this.id,
    required this.badgeId,
    required this.profileId,
    required this.awardedAt,
    this.awardedForId,
    this.awardedForType,
    this.badgeName,
    this.badgeDescription,
    this.badgeIconUrl,
    this.badgeCategory,
    this.badgeRarity,
    this.count = 1,
    this.isStackable = false,
  });

  final String id;
  final String badgeId;
  final String profileId;
  final DateTime awardedAt;
  final String? awardedForId;
  final String? awardedForType;

  // Joined from badge table
  final String? badgeName;
  final String? badgeDescription;
  final String? badgeIconUrl;
  final BadgeCategory? badgeCategory;
  final BadgeRarity? badgeRarity;

  /// How many times this badge has been earned (stackable badges only).
  final int count;
  final bool isStackable;

  factory EarnedBadgeModel.fromJson(Map<String, dynamic> json) {
    final badge = json['badge'] as Map<String, dynamic>?;

    final profileId =
        json['profile_id'] as String? ?? json['student_id'] as String? ?? '';
    final rawDate =
        json['awarded_at'] as String? ?? json['earned_at'] as String?;
    final awardedAt = rawDate != null
        ? DateTime.parse(rawDate)
        : DateTime.now();

    final rawCategory =
        json['badge_category'] as String? ?? badge?['category'] as String?;
    final rawRarity =
        json['badge_rarity'] as String? ?? badge?['rarity'] as String?;

    return EarnedBadgeModel(
      id: json['id'] as String,
      badgeId: json['badge_id'] as String,
      profileId: profileId,
      awardedAt: awardedAt,
      awardedForId: json['awarded_for_id'] as String?,
      awardedForType: json['awarded_for_type'] as String?,
      badgeName: json['badge_name'] as String? ?? badge?['name'] as String?,
      badgeDescription:
          json['badge_description'] as String? ??
          badge?['description'] as String?,
      badgeIconUrl:
          json['badge_icon_url'] as String? ?? badge?['icon_url'] as String?,
      badgeCategory: rawCategory != null
          ? BadgeCategory.fromString(rawCategory)
          : null,
      badgeRarity: rawRarity != null ? BadgeRarity.fromString(rawRarity) : null,
      count: json['count'] as int? ?? 1,
      isStackable: badge?['is_stackable'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'badge_id': badgeId,
    'profile_id': profileId,
    'awarded_at': awardedAt.toIso8601String(),
    'awarded_for_id': awardedForId,
    'awarded_for_type': awardedForType,
  };
}
