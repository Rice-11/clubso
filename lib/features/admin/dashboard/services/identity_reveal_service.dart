/// Lets super admins look up the real author of an anonymous post or event.
/// Every lookup is permanently logged in audit_logs by the database function.
library;

import 'package:clubso/core/services/supabase_service.dart';

class IdentityRevealException implements Exception {
  final String message;
  IdentityRevealException(this.message);

  @override
  String toString() => 'IdentityRevealException: $message';
}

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

class IdentityRevealService {
  IdentityRevealService._();

  static final IdentityRevealService instance = IdentityRevealService._();

  static bool _isValidUuid(String entityId) {
    final uuidRegex = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      caseSensitive: false,
    );
    return uuidRegex.hasMatch(entityId.trim());
  }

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

  /// Looks up the author behind [entityId]; the database logs this reveal in the same transaction.
  Future<RevealedIdentity> revealIdentity(String entityId) async {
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

    Map<String, dynamic> result;
    try {
      result = await SupabaseService.client.rpc(
        'reveal_anonymous_identity',
        params: {'p_entity_id': trimmedId},
      ) as Map<String, dynamic>;
    } on Exception catch (e) {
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

      throw IdentityRevealException(
        'Failed to reveal identity: ${e.toString()}',
      );
    }

    try {
      _validateResponse(result);
    } catch (e) {
      throw IdentityRevealException(
        'Server returned invalid response: ${e.toString()}',
      );
    }

    return RevealedIdentity.fromJson(result);
  }
}
