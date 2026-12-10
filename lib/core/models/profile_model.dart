/// User account profile and permission role.
library;

class ProfileModel {
  final String id;

  final String userId;

  final String? fullName;

  final String email;

  final String? phoneNumber;

  final String? avatarUrl;

  final String role;

  final DateTime? createdAt;

  final DateTime? updatedAt;

  ProfileModel({
    required this.id,
    required this.userId,
    this.fullName,
    required this.email,
    this.phoneNumber,
    this.avatarUrl,
    required this.role,
    this.createdAt,
    this.updatedAt,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      fullName: json['full_name'] as String?,
      email: json['email'] as String,
      phoneNumber: json['phone_number'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      // Fall back to the lowest-privilege role if none is set.
      role: (json['role'] as String?) ?? 'student',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'full_name': fullName,
      'email': email,
      'phone_number': phoneNumber,
      'avatar_url': avatarUrl,
      'role': role,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  String get displayName => fullName ?? email;

  bool get isSuperAdmin => role == 'super_admin';

  bool get isAdmin => role == 'super_admin' || role == 'club_admin';
}
