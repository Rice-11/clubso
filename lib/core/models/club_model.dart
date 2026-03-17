/// Club model for CLUBSO.
///
/// Maps to the `club` table in Supabase.
/// Used by the Club Registry & Directory (FR 2.0).
library;

/// Club status: 'active', 'pending', 'suspended', 'dissolved', 'ghost', 'inactive'.
enum ClubStatus {
  active('active', 'Active'),
  pending('pending', 'Pending'),
  suspended('suspended', 'Suspended'),
  dissolved('dissolved', 'Dissolved'),
  ghost('ghost', 'Ghost'),
  inactive('inactive', 'Inactive');

  final String value;
  final String label;
  const ClubStatus(this.value, this.label);

  static ClubStatus fromValue(String value) {
    return ClubStatus.values.firstWhere(
      (s) => s.value == value.toLowerCase(),
      orElse: () => ClubStatus.active,
    );
  }
}

/// Club category: 'Academic', 'Sports', 'Arts', 'Cultural', etc.
enum ClubCategory {
  academic('Academic'),
  sports('Sports'),
  arts('Arts'),
  cultural('Cultural'),
  general('General');

  final String label;
  const ClubCategory(this.label);

  static ClubCategory fromLabel(String label) {
    return ClubCategory.values.firstWhere(
      (c) => c.label.toLowerCase() == label.toLowerCase(),
      orElse: () => ClubCategory.general,
    );
  }
}

/// Club model with category and faculty association.
///
/// Usage:
/// ```dart
/// final club = ClubModel.fromJson(data);
/// if (club.isAcademic) {
///   // Enforce faculty matching before join
/// }
/// ```
class ClubModel {
  /// Unique club ID (UUID).
  final String id;

  /// Club name.
  final String name;

  /// Club category: 'Academic', 'Sports', 'Arts', 'Cultural', etc.
  final String category;

  /// Club description / about text.
  final String? description;

  /// Faculty ID — non-null for Academic clubs (e.g. FOCS, FOBE).
  final String? facultyId;

  /// Club status: 'active', 'pending', 'suspended', 'dissolved'.
  final String status;

  /// Club logo / avatar URL.
  final String? logoUrl;

  /// Club creation timestamp.
  final DateTime? createdAt;

  /// University ID (NOT NULL in DB).
  final String? universityId;

  /// Total number of members (maintained by Supabase triggers).
  final int? memberCount;

  ClubModel({
    required this.id,
    required this.name,
    required this.category,
    this.description,
    this.facultyId,
    required this.status,
    this.logoUrl,
    this.createdAt,
    this.universityId,
    this.memberCount,
  });

  /// Create ClubModel from JSON map.
  factory ClubModel.fromJson(Map<String, dynamic> json) {
    return ClubModel(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? 'Unnamed Club',
      category: (json['category'] as String?) ?? 'General',
      description: json['description'] as String?,
      facultyId: json['faculty_id'] as String?,
      status: (json['status'] as String?) ?? 'active',
      logoUrl: json['logo_url'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      universityId: json['university_id'] as String?,
      memberCount: json['member_count'] as int?,
    );
  }

  /// Convert ClubModel to JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'description': description,
      'faculty_id': facultyId,
      'status': status,
      'logo_url': logoUrl,
      'created_at': createdAt?.toIso8601String(),
      'university_id': universityId,
      'member_count': memberCount,
    };
  }

  /// Whether this is an Academic club (requires faculty matching).
  bool get isAcademic => category == 'Academic';

  /// Whether this club is currently active.
  bool get isActive => status == 'active';

  /// Display name with category badge.
  String get displayLabel => '$name ($category)';
}
