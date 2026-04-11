/// Centralized Notification Dispatcher for CLUBSO.
///
/// Acts as the system "Switchboard" — all notifications must route through
/// this service. No other feature should directly insert into the
/// `notification` table.
///
/// Integrates with:
///   - [ConflictEngine] for venue conflict alerts
///   - [HealthScoreEngine] for at-risk club warnings
///   - Supabase Realtime for event approval broadcasts
library;

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';
import 'audit_service.dart';
import 'supabase_service.dart';

/// Notification priority levels.
enum NotificationPriority {
  /// Immediate attention — conflict alerts.
  high,

  /// Important — health warnings.
  medium,

  /// Informational — approval broadcasts.
  normal,
}

/// Notification types for routing.
enum NotificationType {
  /// Venue scheduling conflict detected.
  conflictAlert,

  /// Club health score dropped to At-Risk.
  healthWarning,

  /// Event approved — broadcast to students.
  approvalBroadcast,
}

/// Centralized notification dispatcher.
///
/// Usage:
/// ```dart
/// final dispatcher = NotificationDispatcher.instance;
/// dispatcher.startListening(); // Start Realtime listener
///
/// // Manual dispatch (called by engines):
/// await dispatcher.dispatchConflictAlert(
///   eventTitle: 'Robotics Workshop',
///   conflictMessage: 'Overlaps with Chess Club meeting',
/// );
/// ```
class NotificationDispatcher {
  NotificationDispatcher._();

  /// Singleton instance.
  static final NotificationDispatcher instance = NotificationDispatcher._();

  /// Active Realtime subscription for event status changes.
  RealtimeChannel? _eventChannel;

  /// Active Realtime subscription for notification count badge.
  RealtimeChannel? _notificationCountChannel;

  /// Stream controller for unread count updates.
  final _unreadCountController = StreamController<int>.broadcast();

  /// Stream of unread notification counts (for the bell badge).
  Stream<int> get unreadCountStream => _unreadCountController.stream;

  // ============================================================
  // Dispatch Methods
  // ============================================================

  /// Dispatch a high-priority conflict alert to the admin dashboard.
  ///
  /// Called by the event queue when [ConflictEngine] flags an event.
  /// Scoped to a specific university.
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

  /// Dispatch a health warning when a club's score drops below 40.
  ///
  /// Called by the analytics provider when [HealthScoreEngine] returns
  /// an At-Risk status. Scoped to a specific university.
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

    // Also log to activity_logs for audit trail
    await _insertActivityLog(
      action: 'health_warning',
      details: 'Club "$clubName" flagged as At-Risk with score $score.',
    );
  }

  /// Dispatch an approval broadcast to all students.
  ///
  /// Triggered automatically by the Realtime listener when an event
  /// status changes to 'approved'.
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

  // ============================================================
  // Realtime Listener
  // ============================================================

  /// Start listening for event status changes via Supabase Realtime.
  ///
  /// When an event's status changes to 'approved', automatically
  /// dispatches an approval broadcast notification.
  void startListening() {
    // Listen for event status changes
    _eventChannel = SupabaseService.client
        .channel('event_status_changes')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: Tables.event,
          callback: (payload) {
            final newRecord = payload.newRecord;
            final oldRecord = payload.oldRecord;

            // Only trigger on status change to 'approved'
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

    // Listen for new notifications (for unread count badge)
    _notificationCountChannel = SupabaseService.client
        .channel('notification_count')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: Tables.adminNotifications,
          callback: (_) {
            // Refresh unread count on any notification table change
            refreshUnreadCount();
          },
        )
        .subscribe();
  }

  /// Stop all Realtime listeners.
  void stopListening() {
    _eventChannel?.unsubscribe();
    _eventChannel = null;
    _notificationCountChannel?.unsubscribe();
    _notificationCountChannel = null;
  }

  /// Refresh the unread notification count and push to stream.
  Future<void> refreshUnreadCount() async {
    try {
      final response = await SupabaseService.from(
        Tables.adminNotifications,
      ).select().eq('is_read', false).count(CountOption.exact);

      _unreadCountController.add(response.count);
    } catch (_) {
      // Silently fail — badge update is non-critical
    }
  }

  // ============================================================
  // Internal Helpers
  // ============================================================

  /// Insert a notification record into Supabase.
  ///
  /// If [univerityId] is provided, the notification is scoped to that university.
  /// If [adminId] is provided, the notification is sent only to that admin.
  /// If [adminId] is null but [univerityId] is set, the notification is broadcast
  /// to all admins in that university.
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

      // Refresh the unread count after inserting
      await refreshUnreadCount();
    } catch (_) {
      // Log error but don't crash — notifications are non-critical
    }
  }

  /// Map [NotificationType] to the snake_case string stored in DB.
  ///
  /// Must match the values expected by [AdminNotificationModel._parseType].
  String _typeToString(NotificationType type) {
    return switch (type) {
      NotificationType.conflictAlert => 'conflict_alert',
      NotificationType.healthWarning => 'health_warning',
      NotificationType.approvalBroadcast => 'info',
    };
  }

  /// Insert an activity log entry via [AuditService] for audit trail.
  Future<void> _insertActivityLog({
    required String action,
    required String details,
  }) async {
    // Delegate to the centralized AuditService (fire-and-forget)
    AuditService.instance.logAction(
      action: action,
      entity: 'club',
      description: details,
    );
  }

  /// Dispose resources.
  void dispose() {
    stopListening();
    _unreadCountController.close();
  }
}
