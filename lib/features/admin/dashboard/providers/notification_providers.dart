/// Notification providers for the Admin Dashboard.
///
/// Provides:
/// - NotificationDispatcher singleton with Realtime updates
/// - Unread count stream for the notification bell badge
/// - Admin's scoped notification list (university + admin_id)
/// - Mark-as-read functionality
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/notification_service.dart';
import '../models/admin_notification_model.dart';
import '../repositories/admin_notification_repository.dart';
import 'admin_session_provider.dart';

/// Provider for the singleton [NotificationDispatcher].
///
/// Initializes the Realtime listener on first access and cleans up
/// when the provider is disposed.
final notificationServiceProvider = Provider<NotificationDispatcher>((ref) {
  final dispatcher = NotificationDispatcher.instance;

  // Start Realtime listeners
  dispatcher.startListening();

  // Fetch initial unread count
  dispatcher.refreshUnreadCount();

  ref.onDispose(() {
    dispatcher.stopListening();
  });

  return dispatcher;
});

/// Stream provider for the unread notification count.
///
/// Powers the red dot badge on the notification bell.
/// Updates in real-time via Supabase Realtime subscriptions.
final unreadNotificationCountProvider = StreamProvider<int>((ref) {
  // Ensure the dispatcher is initialized and listening
  final dispatcher = ref.watch(notificationServiceProvider);
  return dispatcher.unreadCountStream;
});

/// Provider for fetching all notifications for the current admin.
///
/// Scoped by university_id and admin_id from the admin session.
/// Includes both broadcast (admin_id = null) and personal notifications.
final adminNotificationsProvider = FutureProvider.autoDispose<List<AdminNotificationModel>>((ref) async {
  final session = await ref.watch(adminSessionProvider.future);

  return AdminNotificationRepository.getNotifications(
    univerityId: session.universityId,
    adminId: session.profileId,
  );
});

/// Provider for the unread notification count specific to this admin.
///
/// Scoped by university_id and admin_id.
final adminUnreadCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final session = await ref.watch(adminSessionProvider.future);

  return AdminNotificationRepository.getUnreadCount(
    univerityId: session.universityId,
    adminId: session.profileId,
  );
});

/// Controller for managing notification actions.
final notificationControllerProvider = Provider((ref) {
  return NotificationController(ref);
});

/// Controller for notification actions.
class NotificationController {
  final Ref ref;

  NotificationController(this.ref);

  /// Mark a notification as read.
  Future<void> markAsRead(String notificationId) async {
    await AdminNotificationRepository.markAsRead(
      notificationId: notificationId,
    );

    // Refresh the notifications list
    ref.invalidate(adminNotificationsProvider);
    ref.invalidate(adminUnreadCountProvider);
  }

  /// Mark all notifications as read for this admin.
  Future<void> markAllAsRead() async {
    final session = await ref.read(adminSessionProvider.future);

    await AdminNotificationRepository.markAllAsRead(
      univerityId: session.universityId,
      adminId: session.profileId,
    );

    // Refresh the notifications list
    ref.invalidate(adminNotificationsProvider);
    ref.invalidate(adminUnreadCountProvider);
  }

  /// Delete a notification.
  Future<void> deleteNotification(String notificationId) async {
    await AdminNotificationRepository.deleteNotification(
      notificationId: notificationId,
    );

    // Refresh the notifications list
    ref.invalidate(adminNotificationsProvider);
    ref.invalidate(adminUnreadCountProvider);
  }
}
