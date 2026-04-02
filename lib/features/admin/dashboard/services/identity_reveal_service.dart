/// Identity Reveal Service — "God Mode" for CLUBSO.
///
/// Allows Super Admins to de-anonymize the author of any post or event.
///
/// AUDIT TRAIL IS MANDATORY: [revealIdentity] writes an IDENTITY_REVEAL
/// record to audit_logs before returning data. There is no code path
/// where the identity is returned without a trace.
library;

import 'package:clubso/core/services/supabase_service.dart';

/// Exception thrown when identity reveal validation fails.
class IdentityRevealException implements Exception {
  final String message;
  IdentityRevealException(this.message);

  @override
  String toString() => 'IdentityRevealException: $message';
}

/// Holds the revealed identity returned by the God Mode RPC.
class RevealedIdentity {
  final String entityId;
  final String sourceTable;
  final String creatorId;
  final String fullName;
  final String email;
  final String studentId;
  final DateTime revealedAt;

  const RevealedIdentity({
    required this.entityId,
    required this.sourceTable,
    required this.creatorId,
    required this.fullName,
    required this.email,
    required this.studentId,
    required this.revealedAt,
  });

  factory RevealedIdentity.fromJson(Map<String, dynamic> json) {
    return RevealedIdentity(
      entityId: json['entity_id'] as String,
      sourceTable: (json['source_table'] as String?) ?? 'unknown',
      creatorId: json['creator_id'] as String,
      fullName: json['full_name'] as String,
      email: json['email'] as String,
      studentId: json['student_id'] as String,
      revealedAt: DateTime.now(),
    );
  }
}

/// Singleton service for the God Mode identity reveal feature.
class IdentityRevealService {
  IdentityRevealService._();

  static final IdentityRevealService instance = IdentityRevealService._();

  // ============================================================
  // Validation Helpers
  // ============================================================

  /// Validates that [entityId] is a valid UUID format.
  ///
  /// UUID v4 format: xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx
  /// where x is any hex digit and y is 8, 9, A, or B.
  static bool _isValidUuid(String entityId) {
    final uuidRegex = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      caseSensitive: false,
    );
    return uuidRegex.hasMatch(entityId.trim());
  }

  /// Validates the response contains all required fields.
  static void _validateResponse(Map<String, dynamic> result) {
    final requiredFields = [
      'entity_id',
      'creator_id',
      'full_name',
      'email',
      'student_id'
    ];

    for (final field in requiredFields) {
      if (!result.containsKey(field) || result[field] == null) {
        throw IdentityRevealException(
          'Invalid response: missing or null field "$field".',
        );
      }
    }
  }

  // ============================================================
  // Reveal — FR God Mode
  // ============================================================

  /// Reveals the identity of the author behind [entityId].
  ///
  /// [entityId] must be a valid UUID format.
  ///
  /// The mandatory [IDENTITY_REVEAL] audit entry is written atomically
  /// inside the SQL function — the reveal and audit log are committed
  /// in a single transaction. There is no code path where an identity
  /// is returned without a permanent trace.
  ///
  /// Throws [IdentityRevealException] if:
  /// - entityId is not a valid UUID format
  /// - the entity is not found
  /// - the RPC response is malformed
  /// - the caller is not authorized
  Future<RevealedIdentity> revealIdentity(String entityId) async {
    // ── Step 1: Validate input ──────────────────────────────────────
    final trimmedId = entityId.trim();

    if (trimmedId.isEmpty) {
      throw IdentityRevealException(
        'Entity ID cannot be empty.',
      );
    }

    if (!_isValidUuid(trimmedId)) {
      throw IdentityRevealException(
        'Invalid entity ID format. Expected UUID, got: "$trimmedId".',
      );
    }

    // ── Step 2: Call RPC with error handling ────────────────────────
    Map<String, dynamic> result;
    try {
      result = await SupabaseService.client.rpc(
        'reveal_anonymous_identity',
        params: {'p_entity_id': trimmedId},
      ) as Map<String, dynamic>;
    } on Exception catch (e) {
      // Check if this is a "not found" error from the RPC
      final errorMsg = e.toString().toLowerCase();
      if (errorMsg.contains('not found') ||
          errorMsg.contains('no rows') ||
          errorMsg.contains('404')) {
        throw IdentityRevealException(
          'Entity not found. The post or event with ID "$trimmedId" does not exist '
          'or has been deleted.',
        );
      }

      if (errorMsg.contains('unauthorized') ||
          errorMsg.contains('permission') ||
          errorMsg.contains('forbidden')) {
        throw IdentityRevealException(
          'You are not authorized to reveal this identity. '
          'Only Super Admins can access this feature.',
        );
      }

      // Generic RPC error
      throw IdentityRevealException(
        'Failed to reveal identity: ${e.toString()}',
      );
    }

    // ── Step 3: Validate response structure ─────────────────────────
    try {
      _validateResponse(result);
    } catch (e) {
      throw IdentityRevealException(
        'Server returned invalid response: ${e.toString()}',
      );
    }

    // ── Step 4: Return revealed identity ────────────────────────────
    // Audit log is written atomically inside the SQL function —
    // the reveal and its audit record are committed in the same transaction.
    return RevealedIdentity.fromJson(result);
  }
}
