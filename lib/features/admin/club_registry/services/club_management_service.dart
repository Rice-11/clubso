/// Club Management Service for the Admin Dashboard.
///
/// Handles club status transitions (e.g., marking as ghost, deactivate, restore)
/// and writes audit logs.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clubso/features/mobile/notification/models/notification_model.dart'
    as mobile_notification;
import 'package:clubso/features/mobile/notification/repositories/notification_repository.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../providers/providers.dart';

/// Singleton provider for [ClubManagementService].
final clubManagementServiceProvider = Provider<ClubManagementService>((ref) {
  return ClubManagementService(ref: ref);
});

/// Service to handle club governance status updates.
class ClubManagementService {
  final Ref ref;

  ClubManagementService({required this.ref});

  static const Set<String> _sanctionedStatuses = {
    'inactive',
    'ghost',
    'suspended',
  };

  static const Set<String> _leadershipRoles = {
    'president',
    'vice_president',
    'secretary',
    'treasurer',
    'committee',
  };

  /// Updates the club status and logs the action.
  Future<void> _updateStatus({
    required String clubId,
    required String clubName,
    required String newStatus,
    required String actionLabel,
    String actionType = 'CLUB_STATUS_UPDATE',
    Map<String, dynamic>? additionalMetadata,
    Map<String, dynamic>? extraUpdates,
  }) async {
    final previousStatus = await _fetchClubStatus(clubId);

    // 1. Update in Supabase
    final updates = <String, dynamic>{
      'status': newStatus,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      ...?extraUpdates,
    };
    await SupabaseService.from(Tables.club).update(updates).eq('id', clubId);

    // 2. Audit Trail
    final adminProfile = ref.read(adminProfileProvider).value;
    await AuditService.instance.logAction(
      action: actionType,
      entity: 'club',
      description:
          '[$actionType] Admin ${adminProfile?.id ?? 'unknown'} '
          '$actionLabel club: $clubName from $previousStatus to $newStatus',
      metadata: {
        'club_id': clubId,
        'club_name': clubName,
        'previous_status': previousStatus,
        'new_status': newStatus,
        ...?additionalMetadata,
      },
    );
  }

  Future<String> _fetchClubStatus(String clubId) async {
    final clubRow = await SupabaseService.from(
      Tables.club,
    ).select('status').eq('id', clubId).maybeSingle();

    if (clubRow == null) {
      throw Exception('Club not found.');
    }

    return ((clubRow['status'] as String?) ?? '').toLowerCase();
  }

  Future<List<String>> _resolveLeaderProfileIds(String clubId) async {
    final rows = await SupabaseService.from(Tables.clubMemberships)
        .select('profile_id, role, status')
        .eq('club_id', clubId)
        .eq('status', 'active');

    return (rows as List)
        .where(
          (row) => _leadershipRoles.contains((row['role'] as String?) ?? ''),
        )
        .map((row) => row['profile_id'] as String?)
        .whereType<String>()
        .toSet()
        .toList();
  }

  Future<void> _notifyLeadersOfRestore({
    required String clubId,
    required String clubName,
    required String restoreReason,
    required DateTime recoveryDeadline,
    required DateTime followUpReviewAt,
  }) async {
    final leaderProfileIds = await _resolveLeaderProfileIds(clubId);
    if (leaderProfileIds.isEmpty) return;

    final deadlineText = recoveryDeadline
        .toLocal()
        .toIso8601String()
        .split('T')
        .first;
    final followUpText = followUpReviewAt
        .toLocal()
        .toIso8601String()
        .split('T')
        .first;

    for (final profileId in leaderProfileIds) {
      await NotificationRepository.instance.sendNotification(
        recipientProfileId: profileId,
        type: mobile_notification.NotificationType.announcementPosted,
        title: 'Club Restored to Active',
        body:
            '$clubName has been restored to active status. '
            'Recovery deadline: $deadlineText. '
            'Follow-up review: $followUpText. '
            'Reason: $restoreReason',
        referenceId: clubId,
        referenceType: 'club',
      );
    }
  }

  void _validateReasonAndDeadline({
    required String reason,
    required DateTime recoveryDeadline,
  }) {
    if (reason.trim().isEmpty) {
      throw Exception('A restore reason is required.');
    }

    if (recoveryDeadline.isBefore(DateTime.now())) {
      throw Exception('Recovery deadline must be in the future.');
    }
  }

  /// Records a concrete recovery plan for active low-health clubs.
  Future<void> createRecoveryPlan({
    required String clubId,
    required String clubName,
    required String reason,
    required DateTime recoveryDeadline,
  }) async {
    _validateReasonAndDeadline(
      reason: reason,
      recoveryDeadline: recoveryDeadline,
    );

    final currentStatus = await _fetchClubStatus(clubId);
    if (currentStatus != 'active') {
      throw Exception(
        'Recovery plans are only for active clubs. Current status: $currentStatus.',
      );
    }

    final followUpReviewAt = DateTime.now().toUtc().add(
      const Duration(days: 30),
    );
    final adminProfile = ref.read(adminProfileProvider).value;

    await AuditService.instance.logAction(
      action: 'CLUB_RECOVERY_PLAN',
      entity: 'club',
      description:
          '[CLUB_RECOVERY_PLAN] Admin ${adminProfile?.id ?? 'unknown'} '
          'created a recovery plan for $clubName.',
      metadata: {
        'club_id': clubId,
        'club_name': clubName,
        'operational_status': currentStatus,
        'reason': reason.trim(),
        'recovery_deadline': recoveryDeadline.toUtc().toIso8601String(),
        'follow_up_review_at': followUpReviewAt.toIso8601String(),
      },
    );
  }

  /// Acknowledge low health and keep the club under monitoring.
  Future<void> acknowledgeAndMonitor({
    required String clubId,
    required String clubName,
  }) async {
    final currentStatus = await _fetchClubStatus(clubId);
    if (currentStatus != 'active') {
      throw Exception(
        'Monitoring acknowledgement is only for active clubs. '
        'Current status: $currentStatus.',
      );
    }

    final followUpReviewAt = DateTime.now().toUtc().add(
      const Duration(days: 30),
    );
    final adminProfile = ref.read(adminProfileProvider).value;

    await AuditService.instance.logAction(
      action: 'CLUB_MONITORING_ACK',
      entity: 'club',
      description:
          '[CLUB_MONITORING_ACK] Admin ${adminProfile?.id ?? 'unknown'} '
          'acknowledged monitoring for $clubName.',
      metadata: {
        'club_id': clubId,
        'club_name': clubName,
        'operational_status': currentStatus,
        'follow_up_review_at': followUpReviewAt.toIso8601String(),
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
  Future<void> restoreClub({
    required String clubId,
    required String clubName,
    required String restoreReason,
    required DateTime recoveryDeadline,
  }) async {
    _validateReasonAndDeadline(
      reason: restoreReason,
      recoveryDeadline: recoveryDeadline,
    );

    final previousStatus = await _fetchClubStatus(clubId);
    if (previousStatus == 'active') {
      throw Exception(
        'Club is already active. Restore is only for sanctioned clubs.',
      );
    }
    if (!_sanctionedStatuses.contains(previousStatus)) {
      throw Exception(
        'Restore is only allowed for inactive, ghost, or suspended clubs. '
        'Current status: $previousStatus.',
      );
    }

    final followUpReviewAt = DateTime.now().toUtc().add(
      const Duration(days: 30),
    );

    await _updateStatus(
      clubId: clubId,
      clubName: clubName,
      newStatus: 'active',
      actionLabel: 'restored',
      actionType: 'CLUB_RESTORE',
      extraUpdates: {
        'suspension_reason': null,
        'suspended_at': null,
        'suspended_until': null,
      },
      additionalMetadata: {
        'restore_reason': restoreReason.trim(),
        'recovery_deadline': recoveryDeadline.toUtc().toIso8601String(),
        'follow_up_review_at': followUpReviewAt.toIso8601String(),
      },
    );

    try {
      await _notifyLeadersOfRestore(
        clubId: clubId,
        clubName: clubName,
        restoreReason: restoreReason.trim(),
        recoveryDeadline: recoveryDeadline,
        followUpReviewAt: followUpReviewAt,
      );
    } catch (e) {
      await AuditService.instance.logAction(
        action: 'CLUB_RESTORE_NOTIFICATION_FAILED',
        entity: 'club',
        description:
            '[CLUB_RESTORE_NOTIFICATION_FAILED] Failed to notify leaders for $clubName.',
        metadata: {
          'club_id': clubId,
          'club_name': clubName,
          'error': e.toString(),
        },
      );
    }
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
      final existing = await SupabaseService.from(
        Tables.club,
      ).select('id').ilike('name', newName).neq('id', clubId).maybeSingle();
      if (existing != null) {
        throw Exception(
          'A club named "$newName" already exists. Choose a different name.',
        );
      }
    }

    await SupabaseService.from(Tables.club)
        .update({'name': newName, 'category': newCategory, 'status': newStatus})
        .eq('id', clubId);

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
