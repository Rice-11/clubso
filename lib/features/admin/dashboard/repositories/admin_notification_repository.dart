/// Repository for admin notifications.
///
/// Handles all notification queries scoped by university_id and admin_id.
library;

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/admin_notification_model.dart';

/// Repository for managing admin notifications.
class AdminNotificationRepository {
  AdminNotificationRepository._();

  /// Fetch unread notification count for an admin in a specific university.
  static Future<int> getUnreadCount({
    required String univerityId,
    required String adminId,
  }) async {
    try {
      final response = await SupabaseService.from(Tables.notification)
          .select('id')
          .eq('university_id', univerityId)
          .eq('is_read', false)
          .or('admin_id.is.null,admin_id.eq.$adminId')
          .count();

      return response.count;
    } catch (e) {
      throw Exception('Failed to fetch unread notification count: $e');
    }
  }

  /// Fetch all notifications (read and unread) for an admin in a university.
  ///
  /// Returns notifications that are either:
  /// - Broadcast to all admins in the university (admin_id is null)
  /// - Specifically assigned to this admin
  ///
  /// Sorted by most recent first.
  static Future<List<AdminNotificationModel>> getNotifications({
    required String univerityId,
    required String adminId,
    int limit = 50,
  }) async {
    try {
      final response = await SupabaseService.from(Tables.notification)
          .select()
          .eq('university_id', univerityId)
          .or('admin_id.is.null,admin_id.eq.$adminId')
          .order('created_at', ascending: false)
          .limit(limit);

      return (response as List)
          .map((e) => AdminNotificationModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch notifications: $e');
    }
  }

  /// Mark a notification as read for this admin.
  ///
  /// Updates the `is_read` and `read_at` fields atomically.
  static Future<void> markAsRead({
    required String notificationId,
  }) async {
    try {
      await SupabaseService.from(Tables.notification)
          .update({
            'is_read': true,
            'read_at': DateTime.now().toIso8601String(),
          })
          .eq('id', notificationId);
    } catch (e) {
      throw Exception('Failed to mark notification as read: $e');
    }
  }

  /// Mark all notifications as read for an admin in a university.
  ///
  /// Useful for a "Mark all as read" button.
  static Future<void> markAllAsRead({
    required String univerityId,
    required String adminId,
  }) async {
    try {
      await SupabaseService.from(Tables.notification)
          .update({
            'is_read': true,
            'read_at': DateTime.now().toIso8601String(),
          })
          .eq('university_id', univerityId)
          .eq('is_read', false)
          .or('admin_id.is.null,admin_id.eq.$adminId');
    } catch (e) {
      throw Exception('Failed to mark all notifications as read: $e');
    }
  }

  /// Delete a notification.
  ///
  /// Only super admins should be able to delete notifications.
  static Future<void> deleteNotification({
    required String notificationId,
  }) async {
    try {
      await SupabaseService.from(Tables.notification)
          .delete()
          .eq('id', notificationId);
    } catch (e) {
      throw Exception('Failed to delete notification: $e');
    }
  }
}
