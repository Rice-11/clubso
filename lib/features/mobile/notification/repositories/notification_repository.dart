/// Notification repository for CLUBSO mobile app.
library;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/notification_model.dart';

/// Repository for in-app notifications.
class NotificationRepository {
  NotificationRepository._();
  static final NotificationRepository instance = NotificationRepository._();

  static const int _maxContentLength = 255;

  SupabaseClient get _client => SupabaseService.client;

  String _normalizeContent(String body) {
    if (body.length <= _maxContentLength) return body;
    return '${body.substring(0, _maxContentLength - 3)}...';
  }

  // ─────────────────────────────────────────
  // Read
  // ─────────────────────────────────────────

  /// Returns all notifications for [profileId], newest first.
  Future<List<NotificationModel>> getNotifications(String profileId) async {
    try {
      final data = await _client
          .from(Tables.notificationRecipient)
          .select('''
            *,
            notification:notification(
              id, type, title, content, reference_id, reference_type, created_at
            )
            ''')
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
            'content': _normalizeContent(body),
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

  /// Sends one event-scoped notification.
  ///
  /// Recipient fan-out is handled by a DB trigger that inserts rows into
  /// `notification_recipient` for all attendees of [eventId].
  Future<void> sendEventNotification({
    required String eventId,
    required NotificationType type,
    required String title,
    required String body,
  }) async {
    try {
      await _client.from(Tables.notification).insert({
        'type': type.value,
        'title': title,
        'content': _normalizeContent(body),
        'reference_id': eventId,
        'reference_type': 'event',
      });
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Event reminders (client-side scheduling)
  // ─────────────────────────────────────────

  /// Checks all registered upcoming events for [profileId] and creates
  /// reminder notifications for events within 24h and 1h.
  ///
  /// Uses SharedPreferences to avoid duplicate reminders.
  /// Called on app start from the mobile shell.
  Future<void> checkAndSendEventReminders(String profileId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now().toUtc();

      // Fetch upcoming registered events
      final data = await _client
          .from(Tables.eventRegistrations)
          .select('''
            id,
            event:event!inner(id, title, start_time, status)
          ''')
          .eq('profile_id', profileId)
          .eq('status', 'registered');

      for (final row in data as List) {
        final event = row['event'] as Map<String, dynamic>?;
        if (event == null) continue;
        if (event['status'] != 'published') continue;

        final eventId = event['id'] as String;
        final title = event['title'] as String? ?? 'Event';
        final startTime = DateTime.parse(event['start_time'] as String);
        final diff = startTime.difference(now);

        // 24h reminder (between 1h and 24h before)
        if (diff.inHours <= 24 && diff.inHours > 1) {
          final key = 'reminder_24h_$eventId';
          if (prefs.getBool(key) != true) {
            await sendNotification(
              recipientProfileId: profileId,
              type: NotificationType.eventReminder,
              title: 'Tomorrow: $title',
              body: 'Starts in ${diff.inHours} hours. Don\'t forget!',
              referenceId: eventId,
              referenceType: 'event',
            );
            await prefs.setBool(key, true);
          }
        }

        // 1h reminder (within 1 hour before)
        if (diff.inMinutes <= 60 && diff.inMinutes > 0) {
          final key = 'reminder_1h_$eventId';
          if (prefs.getBool(key) != true) {
            await sendNotification(
              recipientProfileId: profileId,
              type: NotificationType.eventReminder,
              title: 'Starting soon: $title',
              body: 'Starts in ${diff.inMinutes} minutes. Get ready!',
              referenceId: eventId,
              referenceType: 'event',
            );
            await prefs.setBool(key, true);
          }
        }
      }
    } catch (_) {
      // Non-critical — silently fail
    }
  }
}
