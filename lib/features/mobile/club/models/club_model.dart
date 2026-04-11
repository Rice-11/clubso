import 'package:flutter/foundation.dart';

enum ClubStatus {
  active,
  pending,
  suspended,
  inactive,
  dissolved;

  static ClubStatus fromString(String value) => switch (value) {
    'active' => active,
    'pending' => pending,
    'suspended' => suspended,
    'inactive' => inactive,
    'dissolved' => dissolved,
    _ => pending,
  };

  String get value => switch (this) {
    active => 'active',
    pending => 'pending',
    suspended => 'suspended',
    inactive => 'inactive',
    dissolved => 'dissolved',
  };
}

@immutable
class ClubModel {
  const ClubModel({
    required this.id,
    required this.universityId,
    required this.ownerId,
    required this.name,
    required this.description,
    required this.category,
    required this.status,
    this.logoUrl,
    this.bannerUrl,
    this.healthScore = 0,
    this.memberCount = 0,
    required this.createdAt,
    this.updatedAt,
    this.suspensionReason,
    this.suspendedAt,
    this.suspendedUntil,
  });

  final String id;
  final String universityId;

  /// Profile ID of the club president.
  final String ownerId;

  final String name;
  final String description;
  final String category;
  final ClubStatus status;
  final String? logoUrl;
  final String? bannerUrl;
  final int healthScore;
  final int memberCount;
  final DateTime createdAt;
  final DateTime? updatedAt;

  // Suspension metadata
  final String? suspensionReason;
  final DateTime? suspendedAt;
  final DateTime? suspendedUntil;

  factory ClubModel.fromJson(Map<String, dynamic> json) {
    return ClubModel(
      id: json['id'] as String,
      universityId: json['university_id'] as String,
      ownerId: json['owner_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? '',
      status: ClubStatus.fromString(json['status'] as String? ?? 'pending'),
      logoUrl: json['logo_url'] as String?,
      bannerUrl: json['banner_url'] as String?,
      healthScore: json['health_score'] as int? ?? 0,
      memberCount: json['member_count'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      suspensionReason: json['suspension_reason'] as String?,
      suspendedAt: json['suspended_at'] != null
          ? DateTime.parse(json['suspended_at'] as String)
          : null,
      suspendedUntil: json['suspended_until'] != null
          ? DateTime.parse(json['suspended_until'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'university_id': universityId,
    'owner_id': ownerId,
    'name': name,
    'description': description,
    'category': category,
    'status': status.value,
    'logo_url': logoUrl,
    'banner_url': bannerUrl,
    'health_score': healthScore,
    'member_count': memberCount,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
    'suspension_reason': suspensionReason,
    'suspended_at': suspendedAt?.toIso8601String(),
    'suspended_until': suspendedUntil?.toIso8601String(),
  };

  ClubModel copyWith({
    String? id,
    String? universityId,
    String? ownerId,
    String? name,
    String? description,
    String? category,
    ClubStatus? status,
    String? logoUrl,
    String? bannerUrl,
    int? healthScore,
    int? memberCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? suspensionReason,
    DateTime? suspendedAt,
    DateTime? suspendedUntil,
  }) {
    return ClubModel(
      id: id ?? this.id,
      universityId: universityId ?? this.universityId,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      status: status ?? this.status,
      logoUrl: logoUrl ?? this.logoUrl,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      healthScore: healthScore ?? this.healthScore,
      memberCount: memberCount ?? this.memberCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      suspensionReason: suspensionReason ?? this.suspensionReason,
      suspendedAt: suspendedAt ?? this.suspendedAt,
      suspendedUntil: suspendedUntil ?? this.suspendedUntil,
    );
  }
}
