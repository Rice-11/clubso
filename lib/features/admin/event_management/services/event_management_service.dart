/// Event Management Service for CLUBSO — FR 3.2.
///
/// Handles the adjudication lifecycle for pending events:
///
///   [approveEvent]: Calls the `approve_event_and_resolve_conflicts` Supabase
///     RPC. Within a single atomic DB transaction the RPC:
///       1. Approves the target event.
///       2. Auto-rejects all pending events with the same venue and
///          overlapping time window.
///       3. Inserts audit_logs rows for every auto-rejection.
///     The Flutter service then logs the admin's manual decision on top.
///
///   [rejectEvent]: Manual rejection by an admin with a typed reason.
///     Updates status and writes to the audit trail.
library;

import 'package:clubso/core/services/audit_service.dart';
import 'package:clubso/core/services/supabase_service.dart';
import 'package:clubso/core/constants/supabase_constants.dart';
import 'package:clubso/features/mobile/notification/models/notification_model.dart'
    as mobile_notification;
import 'package:clubso/features/mobile/notification/repositories/notification_repository.dart';

/// Singleton service for event adjudication actions.
///
/// Usage:
/// ```dart
/// await EventManagementService.instance.approveEvent(eventId);
/// await EventManagementService.instance.rejectEvent(eventId, reason);
/// ```
class EventManagementService {
  EventManagementService._();

  /// Singleton instance.
  static final EventManagementService instance = EventManagementService._();

  Future<List<String>> _resolveClubLeaderProfileIds(String? clubId) async {
    if (clubId == null || clubId.isEmpty) return const [];
    final rows = await SupabaseService.from(Tables.clubMemberships)
        .select('profile_id, role, status')
        .eq('club_id', clubId)
        .eq('status', 'active');
    return (rows as List)
        .where((row) {
          final role = row['role'] as String? ?? '';
          return role != 'member';
        })
        .map((row) => row['profile_id'] as String?)
        .whereType<String>()
        .toSet()
        .toList();
  }

  Future<Map<String, dynamic>?> _getEventCore(String eventId) async {
    return await SupabaseService.from(
      Tables.event,
    ).select('id, title, club_id').eq('id', eventId).maybeSingle();
  }

  Future<void> _notifyLeaders({
    required String eventId,
    required String title,
    required String body,
    required mobile_notification.NotificationType type,
  }) async {
    final event = await _getEventCore(eventId);
    final leaderProfileIds = await _resolveClubLeaderProfileIds(
      event?['club_id'] as String?,
    );
    for (final profileId in leaderProfileIds) {
      try {
        await NotificationRepository.instance.sendNotification(
          recipientProfileId: profileId,
          type: type,
          title: title,
          body: body,
          referenceId: eventId,
          referenceType: 'event',
        );
      } catch (_) {
        // Keep admin workflow non-blocking.
      }
    }
  }

  Future<void> _notifyEventAttendees({
    required String eventId,
    required String title,
    required String body,
    required mobile_notification.NotificationType type,
  }) async {
    try {
      await NotificationRepository.instance.sendEventNotification(
        eventId: eventId,
        type: type,
        title: title,
        body: body,
      );
    } catch (_) {
      // Keep admin workflow non-blocking.
    }
  }

  // ============================================================
  // Approve — via RPC (atomic + auto-deny)
  // ============================================================

  /// Approves a pending event via the `approve_event_and_resolve_conflicts`
  /// RPC.
  ///
  /// The RPC runs inside a single Postgres transaction:
  ///   1. Approves the target event.
  ///   2. Finds and rejects all pending events that request the same
  ///      venue at an overlapping time.
  ///   3. Inserts server-side `audit_logs` rows for each auto-rejection.
  ///
  /// After the RPC returns, this method logs the admin's manual decision
  /// (including how many events were auto-rejected) to the audit trail.
  Future<void> approveEvent(String eventId, {String? eventTitle}) async {
    // Call the RPC — one round-trip, one transaction.
    final result =
        await SupabaseService.client.rpc(
              'approve_event_and_resolve_conflicts',
              params: {'p_event_id': eventId},
            )
            as Map<String, dynamic>?;

    final autoRejectedCount = (result?['auto_rejected_count'] as int?) ?? 0;
    final autoRejectedIds =
        (result?['auto_rejected_ids'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    // FR 1.3 — Flutter-side audit entry for the admin's manual decision.
    // The server already wrote entries for the automated rejections.
    AuditService.instance.logAction(
      action: 'EVENT_APPROVAL',
      entity: 'event',
      description: autoRejectedCount > 0
          ? 'Approved "${eventTitle ?? eventId}". '
                'Auto-denied $autoRejectedCount conflicting event(s).'
          : 'Approved "${eventTitle ?? eventId}".',
      metadata: {
        'event_id': eventId,
        'new_status': 'approved',
        'auto_rejected_count': autoRejectedCount,
        if (autoRejectedIds.isNotEmpty) 'auto_rejected_ids': autoRejectedIds,
      },
    );

    await _notifyLeaders(
      eventId: eventId,
      type: mobile_notification.NotificationType.applicationApproved,
      title: 'Event Approved',
      body:
          '"${eventTitle ?? eventId}" has been approved. You can publish it when ready.',
    );
  }

  // ============================================================
  // Cancel — admin cancels an already-approved event
  // ============================================================

  /// Cancels an approved event.
  ///
  /// Sets `status = 'cancelled'` and writes to the audit trail so
  /// every cancellation is traceable to the admin who triggered it.
  Future<void> cancelEvent(String eventId, {String? eventTitle}) async {
    final event = await _getEventCore(eventId);
    final resolvedTitle = eventTitle ?? (event?['title'] as String?) ?? eventId;

    await SupabaseService.from(
      Tables.event,
    ).update({'status': 'cancelled'}).eq('id', eventId);

    AuditService.instance.logAction(
      action: 'EVENT_CANCELLATION',
      entity: 'event',
      description: 'Cancelled "$resolvedTitle".',
      metadata: {'event_id': eventId, 'new_status': 'cancelled'},
    );

    await _notifyEventAttendees(
      eventId: eventId,
      type: mobile_notification.NotificationType.eventCancelled,
      title: 'Event Cancelled',
      body: '"$resolvedTitle" has been cancelled by management.',
    );
  }

  // ============================================================
  // Delay — admin marks event as delayed
  // ============================================================

  /// Delays an event with an optional admin-supplied reason.
  ///
  /// Sets `status = 'delayed'`. The [reason] is stored in the audit log
  /// metadata for traceability.
  Future<void> delayEvent(
    String eventId,
    String reason, {
    String? eventTitle,
  }) async {
    final event = await _getEventCore(eventId);
    final resolvedTitle = eventTitle ?? (event?['title'] as String?) ?? eventId;

    await SupabaseService.from(
      Tables.event,
    ).update({'status': 'delayed'}).eq('id', eventId);

    // FR 1.3 — Audit Trail.
    AuditService.instance.logAction(
      action: 'EVENT_DELAY',
      entity: 'event',
      description:
          'Delayed "$resolvedTitle". Reason: ${reason.isNotEmpty ? reason : "No reason provided"}',
      metadata: {
        'event_id': eventId,
        'new_status': 'delayed',
        'delay_reason': reason,
      },
    );

    await _notifyEventAttendees(
      eventId: eventId,
      type: mobile_notification.NotificationType.eventDelayed,
      title: 'Event Delayed',
      body: reason.isEmpty
          ? '"$resolvedTitle" has been delayed by management.'
          : '"$resolvedTitle" has been delayed by management. Reason: $reason',
    );
  }

  // ============================================================
  // Reject — manual admin decision
  // ============================================================

  /// Rejects a pending event with a mandatory admin-supplied reason.
  ///
  /// Sets `status = 'rejected'`. The [reason] is stored in the audit log
  /// metadata so it is traceable without requiring a dedicated DB column.
  Future<void> rejectEvent(
    String eventId,
    String reason, {
    String? eventTitle,
  }) async {
    await SupabaseService.from(
      Tables.event,
    ).update({'status': 'rejected'}).eq('id', eventId);

    // FR 1.3 — Audit Trail.
    AuditService.instance.logAction(
      action: 'EVENT_REJECTION',
      entity: 'event',
      description: 'Rejected "${eventTitle ?? eventId}". Reason: $reason',
      metadata: {
        'event_id': eventId,
        'new_status': 'rejected',
        'rejection_reason': reason,
      },
    );

    await _notifyLeaders(
      eventId: eventId,
      type: mobile_notification.NotificationType.applicationRejected,
      title: 'Event Rejected',
      body:
          '"${eventTitle ?? eventId}" was rejected. Reason: $reason. Please update and resubmit.',
    );
  }
}
