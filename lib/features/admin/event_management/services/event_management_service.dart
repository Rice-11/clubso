/// Handles approving, rejecting, delaying, and cancelling events, plus audit logs and notifications.
library;

import 'package:clubso/core/services/audit_service.dart';
import 'package:clubso/core/services/supabase_service.dart';
import 'package:clubso/core/constants/supabase_constants.dart';
import 'package:clubso/features/mobile/notification/models/notification_model.dart'
    as mobile_notification;
import 'package:clubso/features/mobile/notification/repositories/notification_repository.dart';

class EventManagementService {
  EventManagementService._();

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
        // Do not block the admin action if sending a notification fails.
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
      // Do not block the admin action if sending a notification fails.
    }
  }

  /// Approves a pending event and automatically rejects overlapping pending events at the same venue in one database call.
  Future<void> approveEvent(String eventId, {String? eventTitle}) async {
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

    // Log the admin's manual approval; the database already logged any automatic rejections.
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

  /// Rejects a pending event and saves the reason in the audit log.
  Future<void> rejectEvent(
    String eventId,
    String reason, {
    String? eventTitle,
  }) async {
    await SupabaseService.from(
      Tables.event,
    ).update({'status': 'rejected'}).eq('id', eventId);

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
