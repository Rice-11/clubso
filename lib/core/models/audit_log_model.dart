/// Audit Log model for CLUBSO.
///
/// Maps to the `audit_logs` table in Supabase.
/// Immutable, read-only — logs are insert-only and never modified.
library;

/// A single audit trail entry.
///
/// Usage:
/// ```dart
/// final log = AuditLogModel.fromJson(data);
/// print('${log.actionType} by ${log.adminName}');
/// ```
class AuditLogModel {
  /// Unique log ID (UUID).
  final String id;

  /// Admin profile ID who performed the action.
  final String? adminId;

  /// Action type label (e.g., 'EVENT_APPROVAL', 'SYSTEM_SHUTDOWN').
  final String actionType;

  /// Target entity (e.g., 'event', 'club', 'system').
  final String targetEntity;

  /// Human-readable description of the action.
  final String description;

  /// Flexible metadata — stores "before/after" values, IDs, etc.
  final Map<String, dynamic> metadata;

  /// When the action occurred.
  final DateTime createdAt;

  /// Admin's full name (joined from profile table).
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

  /// Create from Supabase JSON response.
  ///
  /// Supports nested `profile` join for admin name:
  /// ```sql
  /// SELECT *, profile!admin_id(full_name) FROM audit_logs
  /// ```
  factory AuditLogModel.fromJson(Map<String, dynamic> json) {
    // Extract admin name from nested profile join (if present)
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
