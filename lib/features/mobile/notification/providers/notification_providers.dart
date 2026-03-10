/// Notification state management for CLUBSO mobile app.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/errors.dart';
import '../models/notification_model.dart';
import '../repositories/notification_repository.dart';

// ─────────────────────────────────────────
// State
// ─────────────────────────────────────────

class NotificationsState {
  const NotificationsState({
    this.notifications = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<NotificationModel> notifications;
  final bool isLoading;
  final String? errorMessage;

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  NotificationsState copyWith({
    List<NotificationModel>? notifications,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationsState(
      notifications: notifications ?? this.notifications,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

// ─────────────────────────────────────────
// Provider
// ─────────────────────────────────────────

final notificationsProvider =
    NotifierProvider<NotificationsNotifier, NotificationsState>(
      NotificationsNotifier.new,
    );

class NotificationsNotifier extends Notifier<NotificationsState> {
  NotificationRepository get _repo => NotificationRepository.instance;

  @override
  NotificationsState build() => const NotificationsState();

  Future<void> load(String profileId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final notifications = await _repo.getNotifications(profileId);
      state = state.copyWith(isLoading: false, notifications: notifications);
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  Future<void> markAsRead(String recipientId) async {
    // Optimistic update — update UI immediately, sync DB in background.
    state = state.copyWith(
      notifications: state.notifications.map((n) {
        if (n.id == recipientId) return n.copyWith(isRead: true);
        return n;
      }).toList(),
    );
    try {
      await _repo.markAsRead(recipientId);
    } on AppException catch (_) {
      // Non-critical; UI already updated
    }
  }

  Future<void> markAllAsRead(String profileId) async {
    // Optimistic update — update UI immediately, sync DB in background.
    state = state.copyWith(
      notifications: state.notifications
          .map((n) => n.copyWith(isRead: true))
          .toList(),
    );
    try {
      await _repo.markAllAsRead(profileId);
    } on AppException catch (_) {
      // Non-critical; UI already updated
    }
  }
}

// ─────────────────────────────────────────
// Unread badge count (for bottom nav)
// ─────────────────────────────────────────

final unreadNotificationCountProvider = Provider<int>((ref) {
  return ref.watch(notificationsProvider).unreadCount;
});
