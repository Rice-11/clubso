/// One entry in the admin audit trail (insert-only, never edited).
library;

class AuditLogModel {
  final String id;

  final String? adminId;

  final String actionType;

  final String targetEntity;

  final String description;

  /// Extra details like before/after values or related IDs.
  final Map<String, dynamic> metadata;

  final DateTime createdAt;

  final String? adminName;

  const AuditLogModel({
    required this.id,
    this.adminId,
    required this.actionType,
    required this.targetEntity,
    required this.description,
    required this.metadata,
    required this.createdAt,
    this.adminName,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> json) {
    String? name;
    final profile = json['profile'];
    if (profile is Map<String, dynamic>) {
      name = profile['full_name'] as String?;
    }

    return AuditLogModel(
      id: json['id'] as String,
      adminId: json['admin_id'] as String?,
      actionType: json['action_type'] as String? ?? 'UNKNOWN',
      targetEntity: json['target_entity'] as String? ?? 'unknown',
      description: json['description'] as String? ?? '',
      metadata: (json['metadata'] as Map<String, dynamic>?) ?? {},
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      adminName: name,
    );
  }
}
