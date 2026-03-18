import 'package:flutter/foundation.dart';

/// Club role hierarchy (lowest → highest authority).
/// Matches spec: member, committee, secretary, treasurer, vice_president, president
enum MembershipRole {
  member,
  committee,
  secretary,
  treasurer,
  vicePresident,
  president;

  static MembershipRole fromString(String value) => switch (value) {
    'member' => member,
    'committee' => committee,
    'secretary' => secretary,
    'treasurer' => treasurer,
    'vice_president' => vicePresident,
    'president' => president,
    _ => member,
  };

  String get value => switch (this) {
    member => 'member',
    committee => 'committee',
    secretary => 'secretary',
    treasurer => 'treasurer',
    vicePresident => 'vice_president',
    president => 'president',
  };

  String get displayName => switch (this) {
    member => 'Member',
    committee => 'Committee',
    secretary => 'Secretary',
    treasurer => 'Treasurer',
    vicePresident => 'Vice President',
    president => 'President',
  };

  bool get isLeadership => this == vicePresident || this == president;

  bool get isExco =>
      this == secretary ||
      this == treasurer ||
      this == vicePresident ||
      this == president;

  /// True for committee and above — can access the leader dashboard.
  bool get canManageClub => this != member;
}

enum MembershipStatus {
  active,
  inactive,
  suspended,
  banned;

  static MembershipStatus fromString(String value) => switch (value) {
    'active' => active,
    'inactive' => inactive,
    'suspended' => suspended,
    'banned' => banned,
    _ => inactive,
  };

  String get value => switch (this) {
    active => 'active',
    inactive => 'inactive',
    suspended => 'suspended',
    banned => 'banned',
  };

  String get displayLabel => switch (this) {
    active => 'Active',
    inactive => 'Left',
    suspended => 'Suspended',
    banned => 'Banned',
  };
}

@immutable
class ClubMembershipModel {
  const ClubMembershipModel({
    required this.id,
    required this.clubId,
    required this.profileId,
    required this.role,
    required this.status,
    required this.joinedAt,
    this.updatedAt,
    this.suspensionReason,
    this.suspendedUntil,
    this.banReason,
    // Joined fields from club table
    this.clubName,
    this.clubLogoUrl,
    this.clubCategory,
    // Joined fields from profile/student table
    this.memberName,
    this.memberAvatarUrl,
    this.memberEmail,
    this.memberStudentId,
  });

  final String id;
  final String clubId;
  final String profileId;
  final MembershipRole role;
  final MembershipStatus status;
  final DateTime joinedAt;
  final DateTime? updatedAt;
  final String? suspensionReason;
  final DateTime? suspendedUntil;
  final String? banReason;

  // Joined from club
  final String? clubName;
  final String? clubLogoUrl;
  final String? clubCategory;

  // Joined from profile/student
  final String? memberName;
  final String? memberAvatarUrl;
  final String? memberEmail;
  final String? memberStudentId;

  /// Whether a suspension has expired (auto-unsuspend check).
  bool get isSuspensionExpired =>
      status == MembershipStatus.suspended &&
      suspendedUntil != null &&
      DateTime.now().toUtc().isAfter(suspendedUntil!);

  factory ClubMembershipModel.fromJson(Map<String, dynamic> json) {
    return ClubMembershipModel(
      id: json['id'] as String,
      clubId: json['club_id'] as String,
      profileId: json['profile_id'] as String? ?? '',
      role: MembershipRole.fromString(json['role'] as String? ?? 'member'),
      status: MembershipStatus.fromString(
        json['status'] as String? ?? 'inactive',
      ),
      joinedAt: DateTime.parse(json['joined_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      suspensionReason: json['suspension_reason'] as String?,
      suspendedUntil: json['suspended_until'] != null
          ? DateTime.parse(json['suspended_until'] as String)
          : null,
      banReason: json['ban_reason'] as String?,
      // Joined from club (may come from a nested join)
      clubName:
          json['club_name'] as String? ??
          (json['club'] as Map<String, dynamic>?)?['name'] as String?,
      clubLogoUrl:
          json['club_logo_url'] as String? ??
          (json['club'] as Map<String, dynamic>?)?['logo_url'] as String?,
      clubCategory:
          json['club_category'] as String? ??
          (json['club'] as Map<String, dynamic>?)?['category'] as String?,
      // Joined from profile
      memberName:
          json['member_name'] as String? ??
          (json['profile'] as Map<String, dynamic>?)?['full_name'] as String?,
      memberAvatarUrl:
          json['member_avatar_url'] as String? ??
          (json['profile'] as Map<String, dynamic>?)?['avatar_url'] as String?,
      memberEmail:
          json['member_email'] as String? ??
          (json['profile'] as Map<String, dynamic>?)?['email'] as String?,
      memberStudentId: json['member_student_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'club_id': clubId,
    'profile_id': profileId,
    'role': role.value,
    'status': status.value,
    'joined_at': joinedAt.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  ClubMembershipModel copyWith({
    String? id,
    String? clubId,
    String? profileId,
    MembershipRole? role,
    MembershipStatus? status,
    DateTime? joinedAt,
    DateTime? updatedAt,
    String? suspensionReason,
    DateTime? suspendedUntil,
    String? banReason,
    String? clubName,
    String? clubLogoUrl,
    String? clubCategory,
    String? memberName,
    String? memberAvatarUrl,
    String? memberEmail,
    String? memberStudentId,
  }) {
    return ClubMembershipModel(
      id: id ?? this.id,
      clubId: clubId ?? this.clubId,
      profileId: profileId ?? this.profileId,
      role: role ?? this.role,
      status: status ?? this.status,
      joinedAt: joinedAt ?? this.joinedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      suspensionReason: suspensionReason ?? this.suspensionReason,
      suspendedUntil: suspendedUntil ?? this.suspendedUntil,
      banReason: banReason ?? this.banReason,
      clubName: clubName ?? this.clubName,
      clubLogoUrl: clubLogoUrl ?? this.clubLogoUrl,
      clubCategory: clubCategory ?? this.clubCategory,
      memberName: memberName ?? this.memberName,
      memberAvatarUrl: memberAvatarUrl ?? this.memberAvatarUrl,
      memberEmail: memberEmail ?? this.memberEmail,
      memberStudentId: memberStudentId ?? this.memberStudentId,
    );
  }
}
