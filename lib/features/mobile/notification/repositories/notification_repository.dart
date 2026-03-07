/// Notification repository for CLUBSO mobile app.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/notification_model.dart';

/// Repository for in-app notifications.
class NotificationRepository {
  NotificationRepository._();
  static final NotificationRepository instance = NotificationRepository._();

  SupabaseClient get _client => SupabaseService.client;

  // ─────────────────────────────────────────
  // Read
  // ─────────────────────────────────────────

  /// Returns all notifications for [profileId], newest first.
  Future<List<NotificationModel>> getNotifications(String profileId) async {
    try {
      final data = await _client
          .from(Tables.notificationRecipient)
          .select(
            '''
            *,
            notification:notification(
              id, type, title, content, reference_id, reference_type, created_at
            )
            ''',
          )
          .eq('profile_id', profileId)
          .order('created_at', ascending: false);

      return (data as List)
          .map((e) => NotificationModel.fromRecipientJson(e))
          .toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Returns the count of unread notifications for [profileId].
  Future<int> getUnreadCount(String profileId) async {
    try {
      final data = await _client
          .from(Tables.notificationRecipient)
          .select()
          .eq('profile_id', profileId)
          .eq('is_read', false)
          .count(CountOption.exact);

      return data.count;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Mark as read
  // ─────────────────────────────────────────

  /// Marks a single notification recipient row as read.
  Future<void> markAsRead(String recipientId) async {
    try {
      await _client
          .from(Tables.notificationRecipient)
          .update({
            'is_read': true,
            'read_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', recipientId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Marks all notifications for [profileId] as read.
  Future<void> markAllAsRead(String profileId) async {
    try {
      await _client
          .from(Tables.notificationRecipient)
          .update({
            'is_read': true,
            'read_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('profile_id', profileId)
          .eq('is_read', false);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Send (used internally — normally from Edge Functions)
  // ─────────────────────────────────────────

  /// Sends a notification to [recipientProfileId].
  ///
  /// Creates the notification row and a recipient row in one transaction.
  Future<void> sendNotification({
    required String recipientProfileId,
    required NotificationType type,
    required String title,
    required String body,
    String? referenceId,
    String? referenceType,
  }) async {
    try {
      // Create notification
      final notifData = await _client
          .from(Tables.notification)
          .insert({
            'type': type.value,
            'title': title,
            'content': body,
            'reference_id': referenceId,
            'reference_type': referenceType,
          })
          .select('id')
          .single();

      // Create recipient
      await _client.from(Tables.notificationRecipient).insert({
        'notification_id': notifData['id'],
        'profile_id': recipientProfileId,
        'is_read': false,
      });
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }
}
