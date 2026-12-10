/// Tracks a student's membership and role in a club.
library;

class MembershipModel {
  final String id;

  final String clubId;

  final String studentId;

  final String role;

  final String status;

  final DateTime joinedAt;

  final String? studentName;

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

  factory MembershipModel.fromJson(Map<String, dynamic> json) {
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

  /// True if this member holds a club leadership role.
  bool get isExco =>
      role == 'president' ||
      role == 'vice_president' ||
      role == 'secretary' ||
      role == 'treasurer' ||
      role == 'committee';

  bool get isActive => status == 'active';

  bool get isBanned => status == 'banned';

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
