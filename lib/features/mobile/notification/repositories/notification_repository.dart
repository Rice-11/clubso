library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/notification_model.dart';

class NotificationRepository {
  NotificationRepository._();
  static final NotificationRepository instance = NotificationRepository._();

  static const int _maxContentLength = 255;

  SupabaseClient get _client => SupabaseService.client;

  String _normalizeContent(String body) {
    if (body.length <= _maxContentLength) return body;
    return '${body.substring(0, _maxContentLength - 3)}...';
  }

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

  Future<void> sendNotification({
    required String recipientProfileId,
    required NotificationType type,
    required String title,
    required String body,
    String? referenceId,
    String? referenceType,
  }) async {
    try {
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

      await _client.from(Tables.notificationRecipient).insert({
        'notification_id': notifData['id'],
        'profile_id': recipientProfileId,
        'is_read': false,
      });
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Creates one event notification; a database rule automatically sends it to all attendees.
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

  @visibleForTesting
  Set<String> reminderSlotsForDiff(Duration diff) {
    if (diff.inSeconds <= 0) return const {};
    final slots = <String>{};
    if (diff.inDays <= 7 && diff.inHours > 24) {
      slots.add('7d');
    }
    if (diff.inHours <= 24 && diff.inHours > 1) {
      slots.add('24h');
    }
    if (diff.inMinutes <= 60 && diff.inMinutes > 0) {
      slots.add('1h');
    }
    return slots;
  }

  /// Sends 7-day, 24-hour, and 1-hour reminders for upcoming events (saved locally so each fires once).
  Future<void> checkAndSendEventReminders(String profileId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now().toUtc();
      final eventRemindersEnabled =
          prefs.getBool('notif_event_reminders') ?? true;
      if (!eventRemindersEnabled) return;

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
        final status = event['status'] as String? ?? '';
        if (status != 'published' && status != 'delayed') continue;

        final eventId = event['id'] as String;
        final title = event['title'] as String? ?? 'Event';
        final startTime = DateTime.parse(event['start_time'] as String);
        final diff = startTime.difference(now);
        final slots = reminderSlotsForDiff(diff);

        if (slots.contains('7d')) {
          final key = 'reminder_7d_$eventId';
          if (prefs.getBool(key) != true) {
            final days = diff.inDays <= 0 ? 1 : diff.inDays;
            await sendNotification(
              recipientProfileId: profileId,
              type: NotificationType.eventReminder,
              title: 'Upcoming this week: $title',
              body: 'Starts in $days day${days == 1 ? '' : 's'}. Plan ahead!',
              referenceId: eventId,
              referenceType: 'event',
            );
            await prefs.setBool(key, true);
          }
        }

        if (slots.contains('24h')) {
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

        if (slots.contains('1h')) {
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
      // Skip reminder errors quietly so app startup isn't interrupted.
    }
  }
}
