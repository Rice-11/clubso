/// Membership model for CLUBSO.
///
/// Maps to the `club_memberships` table in Supabase.
/// Tracks which students belong to which clubs and their roles.
library;

/// Club membership record.
///
/// Usage:
/// ```dart
/// final membership = MembershipModel.fromJson(data);
/// if (membership.isExco) {
///   // Show in Exco section of club profile
/// }
/// ```
class MembershipModel {
  /// Unique membership ID (UUID).
  final String id;

  /// Club ID (references club.id).
  final String clubId;

  /// Student ID (references student.id or profile.id).
  final String studentId;

  /// Role within the club: 'member', 'president', 'vice_president',
  /// 'secretary', 'treasurer', 'committee'.
  final String role;

  /// Membership status: 'active', 'inactive', 'banned'.
  final String status;

  /// Timestamp when the member joined / applied.
  final DateTime joinedAt;

  /// Associated student name (from joined query, nullable).
  final String? studentName;

  /// Associated student avatar (from joined query, nullable).
  final String? studentAvatarUrl;

  MembershipModel({
    required this.id,
    required this.clubId,
    required this.studentId,
    required this.role,
    required this.status,
    required this.joinedAt,
    this.studentName,
    this.studentAvatarUrl,
  });

  /// Create MembershipModel from JSON map.
  factory MembershipModel.fromJson(Map<String, dynamic> json) {
    // Support nested profile data from joined queries
    final profile = json['profile'] as Map<String, dynamic>?;

    return MembershipModel(
      id: json['id'] as String,
      clubId: json['club_id'] as String,
      studentId: json['student_id'] as String,
      role: (json['role'] as String?) ?? 'member',
      status: (json['status'] as String?) ?? 'active',
      joinedAt: json['joined_at'] != null
          ? DateTime.parse(json['joined_at'] as String)
          : DateTime.now(),
      studentName: profile?['full_name'] as String?,
      studentAvatarUrl: profile?['avatar_url'] as String?,
    );
  }

  /// Convert MembershipModel to JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'club_id': clubId,
      'student_id': studentId,
      'role': role,
      'status': status,
      'joined_at': joinedAt.toIso8601String(),
    };
  }

  /// Whether this member is part of the Executive Committee (Exco).
  bool get isExco =>
      role == 'president' ||
      role == 'vice_president' ||
      role == 'secretary' ||
      role == 'treasurer' ||
      role == 'committee';

  /// Whether membership is currently active.
  bool get isActive => status == 'active';

  /// Whether membership has been banned.
  bool get isBanned => status == 'banned';

  /// Human-readable role label.
  String get roleLabel {
    switch (role) {
      case 'president':
        return 'President';
      case 'vice_president':
        return 'Vice President';
      case 'secretary':
        return 'Secretary';
      case 'treasurer':
        return 'Treasurer';
      case 'committee':
        return 'Committee';
      case 'member':
        return 'Member';
      default:
        return role;
    }
  }
}
