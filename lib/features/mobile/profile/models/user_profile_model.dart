import 'package:flutter/foundation.dart';

/// Extended student profile — combines profile + student table data.
@immutable
class UserProfileModel {
  const UserProfileModel({
    required this.profileId,
    required this.userId,
    required this.email,
    required this.fullName,
    this.username,
    this.avatarUrl,
    this.phoneNumber,
    this.bio,
    // Student-specific
    required this.studentId,
    required this.universityId,
    this.universityName,
    this.faculty,
    this.programme,
    this.yearOfStudy,
    this.semester,
    this.portfolioUrl,
    this.interests = const [],
    this.skillTags = const [],
    this.showcaseBadgeIds = const [],
    required this.createdAt,
    this.updatedAt,
    this.isActive = true,
    this.is2FAEnabled = false,
  });

  final String profileId;
  final String userId;
  final String email;
  final String fullName;
  final String? username;
  final String? avatarUrl;
  final String? phoneNumber;
  final String? bio;

  // From student table
  final String studentId;
  final String universityId;
  final String? universityName;
  final String? faculty;
  final String? programme;

  /// Auto-calculated from enrolment date (trimester: 3 sems/year, 4 months/sem).
  final int? yearOfStudy;

  /// Auto-calculated semester within the current academic year (1–3).
  final int? semester;

  final String? portfolioUrl;

  /// Interest tags (profile table).
  final List<String> interests;

  /// Skill tags (student table).
  final List<String> skillTags;

  /// Up to 3 badge IDs shown on public profile (spec: max 3).
  final List<String> showcaseBadgeIds;

  final DateTime createdAt;
  final DateTime? updatedAt;

  /// Whether the account is active.
  final bool isActive;

  /// Whether two-factor authentication is enabled.
  final bool is2FAEnabled;

  String get displayName => fullName;

  // ─── Academic year / semester helpers ───────────────────────────────────────

  /// Calculates the academic year from [enrolledAt] using a trimester model:
  /// 3 semesters per year, ~4 months each.
  static int _calcYear(DateTime enrolledAt) {
    final months = DateTime.now().difference(enrolledAt).inDays ~/ 30;
    return (months ~/ 12).clamp(0, 9) + 1;
  }

  /// Calculates the semester within the current academic year (1, 2, or 3).
  static int _calcSem(DateTime enrolledAt) {
    final months = DateTime.now().difference(enrolledAt).inDays ~/ 30;
    return ((months % 12) ~/ 4).clamp(0, 2) + 1;
  }

  // ─── fromJson ───────────────────────────────────────────────────────────────

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    dynamic rawStudent = json['student'];
    final student = rawStudent is List
        ? (rawStudent.isNotEmpty ? rawStudent.first as Map<String, dynamic> : null)
        : rawStudent as Map<String, dynamic>?;

    final universityMap = student?['university'] as Map<String, dynamic>?;

    // Prefer the stored academic_year / semester columns that the student
    // entered during registration. Fall back to auto-calculation from the
    // enrolment date for legacy rows that pre-date the wizard.
    final storedYear = student?['academic_year'] as int?;
    final storedSem = student?['semester'] as int?;

    final enrolledAt = student?['created_at'] != null
        ? DateTime.tryParse(student!['created_at'] as String)
        : null;
    final calcYear = enrolledAt != null ? _calcYear(enrolledAt) : null;
    final calcSem = enrolledAt != null ? _calcSem(enrolledAt) : null;

    return UserProfileModel(
      profileId: json['id'] as String,
      userId: json['user_id'] as String,
      email: json['email'] as String,
      fullName: json['full_name'] as String? ?? '',
      username: json['username'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      phoneNumber: json['phone_number'] as String?,
      bio: json['bio'] as String?,
      studentId: student?['student_id_number'] as String? ?? '',
      universityId: student?['university_id'] as String? ?? '',
      universityName: universityMap?['name'] as String?,
      faculty: student?['faculty'] as String?,
      programme: student?['program'] as String?,
      yearOfStudy: storedYear ?? calcYear,
      semester: storedSem ?? calcSem,
      portfolioUrl: student?['portfolio_url'] as String?,
      interests: (json['interests'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      skillTags: (student?['skill_tags'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      showcaseBadgeIds: (json['showcase_badge_ids'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      isActive: json['is_active'] as bool? ?? true,
      is2FAEnabled: json['is_2fa_enabled'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': profileId,
        'user_id': userId,
        'email': email,
        'full_name': fullName,
        'avatar_url': avatarUrl,
        'phone_number': phoneNumber,
        'bio': bio,
        'university_id': universityId,
        'interests': interests,
        'showcase_badge_ids': showcaseBadgeIds,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
        'is_active': isActive,
        'is_2fa_enabled': is2FAEnabled,
      };

  UserProfileModel copyWith({
    String? profileId,
    String? userId,
    String? email,
    String? fullName,
    String? username,
    String? avatarUrl,
    String? phoneNumber,
    String? bio,
    String? studentId,
    String? universityId,
    String? universityName,
    String? faculty,
    String? programme,
    int? yearOfStudy,
    int? semester,
    String? portfolioUrl,
    List<String>? interests,
    List<String>? skillTags,
    List<String>? showcaseBadgeIds,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
    bool? is2FAEnabled,
  }) {
    return UserProfileModel(
      profileId: profileId ?? this.profileId,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      bio: bio ?? this.bio,
      studentId: studentId ?? this.studentId,
      universityId: universityId ?? this.universityId,
      universityName: universityName ?? this.universityName,
      faculty: faculty ?? this.faculty,
      programme: programme ?? this.programme,
      yearOfStudy: yearOfStudy ?? this.yearOfStudy,
      semester: semester ?? this.semester,
      portfolioUrl: portfolioUrl ?? this.portfolioUrl,
      interests: interests ?? this.interests,
      skillTags: skillTags ?? this.skillTags,
      showcaseBadgeIds: showcaseBadgeIds ?? this.showcaseBadgeIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      is2FAEnabled: is2FAEnabled ?? this.is2FAEnabled,
    );
  }
}
