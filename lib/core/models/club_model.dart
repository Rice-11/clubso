/// Represents a student club.
library;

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

class ClubModel {
  final String id;

  final String name;

  final String category;

  final String? description;

  /// Set for Academic clubs so students can be matched by faculty.
  final String? facultyId;

  final String status;

  final String? logoUrl;

  final DateTime? createdAt;

  final String? universityId;

  /// Updated automatically by the database.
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

  bool get isAcademic => category == 'Academic';

  bool get isActive => status == 'active';

  String get displayLabel => '$name ($category)';
}
