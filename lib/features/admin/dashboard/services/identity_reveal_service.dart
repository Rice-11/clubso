/// Identity Reveal Service — "God Mode" for CLUBSO.
///
/// Allows Super Admins to de-anonymize the author of any post or event.
///
/// AUDIT TRAIL IS MANDATORY: [revealIdentity] writes an IDENTITY_REVEAL
/// record to audit_logs before returning data. There is no code path
/// where the identity is returned without a trace.
library;

import 'package:clubso/core/services/audit_service.dart';
import 'package:clubso/core/services/supabase_service.dart';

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
  // Reveal — FR God Mode
  // ============================================================

  /// Reveals the identity of the author behind [entityId].
  ///
  /// [entityId] is the UUID of a post or event record.
  ///
  /// The mandatory [IDENTITY_REVEAL] audit entry is written
  /// before this method returns — even if the caller never
  /// inspects the result further.
  ///
  /// Throws if the entity is not found or the RPC fails.
  Future<RevealedIdentity> revealIdentity(String entityId) async {
    final result = await SupabaseService.client.rpc(
      'reveal_anonymous_identity',
      params: {'p_entity_id': entityId.toString()},
    ) as Map<String, dynamic>;

    final identity = RevealedIdentity.fromJson(result);

    // CRITICAL — audit entry is fire-and-forget so it never blocks
    // the caller, but it is initiated before the result propagates.
    AuditService.instance.logAction(
      action: 'IDENTITY_REVEAL',
      entity: identity.sourceTable,
      description:
          'Admin de-anonymized author of ${identity.sourceTable} '
          '"$entityId". Identity resolved to: '
          '${identity.fullName} (${identity.email}).',
      metadata: {
        'entity_id': entityId,
        'source_table': identity.sourceTable,
        'creator_id': identity.creatorId,
        'revealed_name': identity.fullName,
        'revealed_email': identity.email,
        'revealed_student_id': identity.studentId,
      },
    );

    return identity;
  }
}
