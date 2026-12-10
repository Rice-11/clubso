/// Records important admin actions in an insert-only audit log.
library;

import '../constants/supabase_constants.dart';
import '../models/audit_log_model.dart';
import 'supabase_service.dart';

class AuditService {
  AuditService._();

  static final AuditService instance = AuditService._();

  // Remember the current user's profile ID so we do not look it up on every log.
  String? _cachedProfileId;
  String? _cachedUserId;

  /// Saves an admin action without ever throwing errors that could break the UI.
  Future<void> logAction({
    required String action,
    required String entity,
    String description = '',
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final userId = SupabaseService.currentUser?.id;

      if (userId != null && userId != _cachedUserId) {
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
      // Ignore errors so logging never breaks admin actions.
    }
  }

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
