/// Notification providers for the Admin Dashboard.
///
/// Provides the NotificationDispatcher singleton and a Realtime-backed
/// unread count stream for the notification bell badge.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/notification_service.dart';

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
