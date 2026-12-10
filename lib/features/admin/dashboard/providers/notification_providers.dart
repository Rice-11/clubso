import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/notification_service.dart';
import '../models/admin_notification_model.dart';
import '../repositories/admin_notification_repository.dart';
import 'admin_session_provider.dart';

/// Starts the live notification listener and cleans it up when no longer needed.
final notificationServiceProvider = Provider<NotificationDispatcher>((ref) {
  final dispatcher = NotificationDispatcher.instance;

  dispatcher.startListening();
  dispatcher.refreshUnreadCount();

  ref.onDispose(() {
    dispatcher.stopListening();
  });

  return dispatcher;
});

final unreadNotificationCountProvider = StreamProvider<int>((ref) {
  final dispatcher = ref.watch(notificationServiceProvider);
  return dispatcher.unreadCountStream;
});

final adminNotificationsProvider = FutureProvider<List<AdminNotificationModel>>(
  (ref) async {
    final session = await ref.watch(adminSessionProvider.future);

    return AdminNotificationRepository.getNotifications(
      univerityId: session.universityId,
      adminId: session.profileId,
    );
  },
);

/// Counts unread items from [adminNotificationsProvider] so the bell and dropdown share one query.
final adminUnreadCountProvider = Provider<int>((ref) {
  final notificationsAsync = ref.watch(adminNotificationsProvider);

  return notificationsAsync.maybeWhen(
    data: (notifications) => notifications.where((n) => !n.isRead).length,
    orElse: () => 0,
  );
});

final notificationControllerProvider = Provider((ref) {
  return NotificationController(ref);
});

class NotificationController {
  final Ref ref;

  NotificationController(this.ref);

  Future<void> markAsRead(String notificationId) async {
    await AdminNotificationRepository.markAsRead(
      notificationId: notificationId,
    );

    ref.invalidate(adminNotificationsProvider);
  }

  Future<void> markAllAsRead() async {
    final session = await ref.read(adminSessionProvider.future);

    await AdminNotificationRepository.markAllAsRead(
      univerityId: session.universityId,
      adminId: session.profileId,
    );

    ref.invalidate(adminNotificationsProvider);
  }

  Future<void> deleteNotification(String notificationId) async {
    await AdminNotificationRepository.deleteNotification(
      notificationId: notificationId,
    );

    ref.invalidate(adminNotificationsProvider);
  }
}
