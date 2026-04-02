/// Club Management Service for the Admin Dashboard.
///
/// Handles club status transitions (e.g., marking as ghost, deactivate, restore)
/// and writes audit logs.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../mobile/club/providers/club_registry_providers.dart';

/// Singleton provider for [ClubManagementService].
final clubManagementServiceProvider = Provider<ClubManagementService>((ref) {
  return ClubManagementService(ref: ref);
});

/// Service to handle club governance status updates.
class ClubManagementService {
  final Ref ref;

  ClubManagementService({required this.ref});

  /// Updates the club status and logs the action.
  Future<void> _updateStatus({
    required String clubId,
    required String clubName,
    required String newStatus,
    required String actionLabel,
  }) async {
    // 1. Update in Supabase
    await SupabaseService.from(Tables.club)
        .update({'status': newStatus})
        .eq('id', clubId);

    // 2. Audit Trail
    final adminProfile = ref.read(adminProfileProvider).value;
    AuditService.instance.logAction(
      action: 'CLUB_STATUS_UPDATE',
      entity: 'club',
      description:
          '[CLUB_STATUS_UPDATE] Admin ${adminProfile?.id ?? 'unknown'} '
          '$actionLabel club: $clubName to $newStatus',
      metadata: {
        'club_id': clubId,
        'club_name': clubName,
        'new_status': newStatus,
      },
    );
  }

  /// Marks a club as "ghost" (monitoring for 30 days due to inactivity).
  Future<void> markAsGhost(String clubId, String clubName) async {
    await _updateStatus(
      clubId: clubId,
      clubName: clubName,
      newStatus: 'ghost',
      actionLabel: 'marked as ghost',
    );
  }

  /// Deactivates a club (temporarily suspended from booking venues).
  Future<void> deactivateClub(String clubId, String clubName) async {
    await _updateStatus(
      clubId: clubId,
      clubName: clubName,
      newStatus: 'inactive',
      actionLabel: 'deactivated',
    );
  }

  /// Permanently dissolves a club (irreversible governance action).
  Future<void> dissolveClub(String clubId, String clubName) async {
    await _updateStatus(
      clubId: clubId,
      clubName: clubName,
      newStatus: 'dissolved',
      actionLabel: 'dissolved',
    );
  }

  /// Restores a club to active status.
  Future<void> restoreClub(String clubId, String clubName) async {
    await _updateStatus(
      clubId: clubId,
      clubName: clubName,
      newStatus: 'active',
      actionLabel: 'restored',
    );
  }

  /// Updates a club's name, category, and status.
  ///
  /// Guards against duplicate names (case-insensitive, excluding the club
  /// being edited). Writes an audit trail entry on success.
  Future<void> updateClubDetails({
    required String clubId,
    required String oldName,
    required String newName,
    required String newCategory,
    required String newStatus,
  }) async {
    // Duplicate name guard — only check if the name actually changed.
    if (newName.toLowerCase() != oldName.toLowerCase()) {
      final existing = await SupabaseService.from(Tables.club)
          .select('id')
          .ilike('name', newName)
          .neq('id', clubId)
          .maybeSingle();
      if (existing != null) {
        throw Exception(
          'A club named "$newName" already exists. Choose a different name.',
        );
      }
    }

    await SupabaseService.from(Tables.club).update({
      'name': newName,
      'category': newCategory,
      'status': newStatus,
    }).eq('id', clubId);

    final adminProfile = ref.read(adminProfileProvider).value;
    AuditService.instance.logAction(
      action: 'CLUB_DETAILS_UPDATE',
      entity: 'club',
      description:
          '[CLUB_DETAILS_UPDATE] Admin ${adminProfile?.id ?? 'unknown'} '
          'updated details for club: $oldName',
      metadata: {
        'club_id': clubId,
        'old_name': oldName,
        'new_name': newName,
        'new_category': newCategory,
        'new_status': newStatus,
      },
    );
  }
}
