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
  Future<void> approveEvent(
    String eventId, {
    String? eventTitle,
  }) async {
    // Call the RPC — one round-trip, one transaction.
    final result = await SupabaseService.client.rpc(
      'approve_event_and_resolve_conflicts',
      params: {'p_event_id': eventId},
    ) as Map<String, dynamic>?;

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
  }

  // ============================================================
  // Cancel — admin cancels an already-approved event
  // ============================================================

  /// Cancels an approved event.
  ///
  /// Sets `status = 'cancelled'` and writes to the audit trail so
  /// every cancellation is traceable to the admin who triggered it.
  Future<void> cancelEvent(
    String eventId, {
    String? eventTitle,
  }) async {
    await SupabaseService.from(Tables.event)
        .update({'status': 'cancelled'})
        .eq('id', eventId);

    AuditService.instance.logAction(
      action: 'EVENT_CANCELLATION',
      entity: 'event',
      description: 'Cancelled "${eventTitle ?? eventId}".',
      metadata: {
        'event_id': eventId,
        'new_status': 'cancelled',
      },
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
    await SupabaseService.from(Tables.event)
        .update({'status': 'delayed'})
        .eq('id', eventId);

    // FR 1.3 — Audit Trail.
    AuditService.instance.logAction(
      action: 'EVENT_DELAY',
      entity: 'event',
      description: 'Delayed "${eventTitle ?? eventId}". Reason: ${reason.isNotEmpty ? reason : "No reason provided"}',
      metadata: {
        'event_id': eventId,
        'new_status': 'delayed',
        'delay_reason': reason,
      },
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
    await SupabaseService.from(Tables.event)
        .update({'status': 'rejected'})
        .eq('id', eventId);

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
  }
}
