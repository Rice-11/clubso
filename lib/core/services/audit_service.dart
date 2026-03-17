/// Audit Service for CLUBSO — FR 1.3.
///
/// Centralized service for recording all critical admin actions.
/// Implements fire-and-forget async logging so it never blocks the UI.
///
/// All audit entries are immutable — insert-only, no update or delete.
library;

import '../constants/supabase_constants.dart';
import '../models/audit_log_model.dart';
import 'supabase_service.dart';

/// Singleton audit trail service.
///
/// Usage:
/// ```dart
/// // Fire-and-forget — never awaited in UI code
/// AuditService.instance.logAction(
///   action: 'EVENT_APPROVAL',
///   entity: 'event',
///   description: 'Approved "Robotics Workshop"',
///   metadata: {'event_id': '...', 'new_status': 'approved'},
/// );
/// ```
class AuditService {
  AuditService._();

  /// Singleton instance.
  static final AuditService instance = AuditService._();

  // Cache the resolved admin profile ID for the current auth session.
  // Cleared when a different user ID is observed, preventing stale reads
  // across sign-out / sign-in cycles.
  String? _cachedProfileId;
  String? _cachedUserId;

  // ============================================================
  // Write — Fire-and-Forget Logging
  // ============================================================

  /// Record an admin action in the audit trail.
  ///
  /// This method is intentionally fire-and-forget: it catches all errors
  /// internally so a logging failure can never crash admin workflows.
  ///
  /// The [action] should be a constant label like:
  /// - `EVENT_APPROVAL`, `EVENT_REJECTION`
  /// - `SYSTEM_SHUTDOWN`, `SYSTEM_RESTORE`
  /// - `HEALTH_WARNING`
  ///
  /// The [entity] identifies the target domain:
  /// - `'event'`, `'club'`, `'system'`
  Future<void> logAction({
    required String action,
    required String entity,
    String description = '',
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Resolve admin profile ID — cached for the session to avoid
      // a redundant DB round-trip on every log entry.
      final userId = SupabaseService.currentUser?.id;

      if (userId != null && userId != _cachedUserId) {
        // Auth user changed (sign-out / sign-in) — refresh cache.
        final profile = await SupabaseService.from(
          Tables.profile,
        ).select('id').eq('user_id', userId).maybeSingle();

        _cachedUserId = userId;
        _cachedProfileId = profile?['id'] as String?;
      }

      final adminProfileId = userId != null ? _cachedProfileId : null;

      await SupabaseService.from(Tables.auditLogs).insert({
        'admin_id': adminProfileId,
        'action_type': action,
        'target_entity': entity,
        'description': description,
        'metadata': metadata ?? {},
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      // Silently fail — audit logging is non-critical and must never
      // block or crash the admin UI. The entry is simply lost.
    }
  }

  // ============================================================
  // Read — Paginated Fetch
  // ============================================================

  /// Fetch audit logs with admin profile join, ordered newest-first.
  ///
  /// Uses Supabase foreign-key join to resolve admin names:
  /// `profile!admin_id(full_name)`.
  Future<List<AuditLogModel>> fetchLogs({
    int limit = 50,
    int offset = 0,
  }) async {
    final response = await SupabaseService.from(Tables.auditLogs)
        .select('*, profile!admin_id(full_name)')
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);

    return (response as List)
        .map((json) => AuditLogModel.fromJson(json))
        .toList();
  }
}
