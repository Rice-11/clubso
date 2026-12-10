/// Sends admin alerts and broadcasts newly approved events in real time.
library;

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';
import 'audit_service.dart';
import 'supabase_service.dart';

enum NotificationPriority {
  high,
  medium,
  normal,
}

enum NotificationType {
  conflictAlert,
  healthWarning,
  approvalBroadcast,
}

class NotificationDispatcher {
  NotificationDispatcher._();

  static final NotificationDispatcher instance = NotificationDispatcher._();

  RealtimeChannel? _eventChannel;

  RealtimeChannel? _notificationCountChannel;

  final _unreadCountController = StreamController<int>.broadcast();

  Stream<int> get unreadCountStream => _unreadCountController.stream;

  /// Sends a venue conflict alert to admins at a university.
  Future<void> dispatchConflictAlert({
    required String eventTitle,
    required String conflictMessage,
    required String univerityId,
    String? adminId,
  }) async {
    await _insertNotification(
      type: NotificationType.conflictAlert,
      priority: NotificationPriority.high,
      title: '⚠️ Venue Conflict: $eventTitle',
      body: conflictMessage,
      univerityId: univerityId,
      adminId: adminId,
    );
  }

  /// Sends a low health score warning for a club and records it in the audit log.
  Future<void> dispatchHealthWarning({
    required String clubName,
    required int score,
    required String univerityId,
    String? adminId,
  }) async {
    await _insertNotification(
      type: NotificationType.healthWarning,
      priority: NotificationPriority.medium,
      title: '🏥 At-Risk Club: $clubName',
      body:
          '$clubName has a health score of $score. '
          'Review recommended to prevent club inactivity.',
      univerityId: univerityId,
      adminId: adminId,
    );

    await _insertActivityLog(
      action: 'health_warning',
      details: 'Club "$clubName" flagged as At-Risk with score $score.',
    );
  }

  /// Broadcasts an announcement when an event is approved.
  Future<void> dispatchApprovalBroadcast({
    required String eventId,
    required String eventTitle,
  }) async {
    await _insertNotification(
      type: NotificationType.approvalBroadcast,
      priority: NotificationPriority.normal,
      title: '🎉 New Event: $eventTitle',
      body: 'A new event "$eventTitle" has been approved. Check it out!',
    );
  }

  /// Starts listening for newly approved events and unread admin alerts.
  void startListening() {
    _eventChannel = SupabaseService.client
        .channel('event_status_changes')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: Tables.event,
          callback: (payload) {
            final newRecord = payload.newRecord;
            final oldRecord = payload.oldRecord;

            if (newRecord['status'] == 'approved' &&
                oldRecord['status'] != 'approved') {
              dispatchApprovalBroadcast(
                eventId: newRecord['id'] as String? ?? '',
                eventTitle: newRecord['title'] as String? ?? 'Unknown Event',
              );
            }
          },
        )
        .subscribe();

    _notificationCountChannel = SupabaseService.client
        .channel('notification_count')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: Tables.adminNotifications,
          callback: (_) {
            refreshUnreadCount();
          },
        )
        .subscribe();
  }

  void stopListening() {
    _eventChannel?.unsubscribe();
    _eventChannel = null;
    _notificationCountChannel?.unsubscribe();
    _notificationCountChannel = null;
  }

  Future<void> refreshUnreadCount() async {
    try {
      final response = await SupabaseService.from(
        Tables.adminNotifications,
      ).select().eq('is_read', false).count(CountOption.exact);

      _unreadCountController.add(response.count);
    } catch (_) {
      // Ignore errors so badge updates never crash the app.
    }
  }

  /// Saves an admin alert for one admin, or for all admins at a university if [adminId] is null.
  Future<void> _insertNotification({
    required NotificationType type,
    required NotificationPriority priority,
    required String title,
    required String body,
    String? univerityId,
    String? adminId,
  }) async {
    try {
      await SupabaseService.from(Tables.adminNotifications).insert({
        'type': _typeToString(type),
        'title': title,
        'body': body,
        'priority': priority.name,
        'is_read': false,
        'university_id': univerityId,
        'admin_id': adminId,
        'created_at': DateTime.now().toIso8601String(),
      });

      await refreshUnreadCount();
    } catch (_) {
      // Ignore errors so notifications never crash the app.
    }
  }

  /// Must match the strings expected by AdminNotificationModel._parseType.
  String _typeToString(NotificationType type) {
    return switch (type) {
      NotificationType.conflictAlert => 'conflict_alert',
      NotificationType.healthWarning => 'health_warning',
      NotificationType.approvalBroadcast => 'info',
    };
  }

  Future<void> _insertActivityLog({
    required String action,
    required String details,
  }) async {
    AuditService.instance.logAction(
      action: action,
      entity: 'club',
      description: details,
    );
  }

  void dispose() {
    stopListening();
    _unreadCountController.close();
  }
}
