/// Profile model for CLUBSO users.
///
/// Maps to the `profile` table in Supabase.
/// Includes role for RBAC (Role-Based Access Control).
library;

/// User profile with role information.
///
/// Usage:
/// ```dart
/// final profile = ProfileModel.fromJson(data);
/// if (profile.role == 'super_admin') {
///   // Grant admin access
/// }
/// ```
class ProfileModel {
  /// Unique profile ID (auto-generated).
  final String id;

  /// Auth user ID (references auth.users).
  final String userId;

  /// User's full name.
  final String? fullName;

  /// User's email address.
  final String email;

  /// User's phone number.
  final String? phoneNumber;

  /// Avatar image URL.
  final String? avatarUrl;

  /// User role for RBAC.
  /// Values: 'super_admin', 'club_admin', 'student'
  final String role;

  /// Profile creation timestamp.
  final DateTime? createdAt;

  /// Profile last update timestamp.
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

  /// Create ProfileModel from JSON map.
  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      fullName: json['full_name'] as String?,
      email: json['email'] as String,
      phoneNumber: json['phone_number'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      // Defaults to 'student' for security if role is missing
      role: (json['role'] as String?) ?? 'student',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  /// Convert ProfileModel to JSON map.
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

  /// Display name (falls back to email if no full name).
  String get displayName => fullName ?? email;

  /// Check if user is super admin.
  bool get isSuperAdmin => role == 'super_admin';

  /// Check if user is any admin role.
  bool get isAdmin => role == 'super_admin' || role == 'club_admin';
}
