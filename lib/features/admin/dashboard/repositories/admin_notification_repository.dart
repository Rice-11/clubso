import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/admin_notification_model.dart';

class AdminNotificationRepository {
  AdminNotificationRepository._();

  static Future<int> getUnreadCount({
    required String univerityId,
    required String adminId,
  }) async {
    try {
      final response = await SupabaseService.from(Tables.adminNotifications)
          .select('id')
          .eq('university_id', univerityId)
          .eq('is_read', false)
          .or('admin_id.is.null,admin_id.eq.$adminId')
          .count(CountOption.exact);

      return response.count;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    } catch (e) {
      throw NetworkException.serverError(e.toString());
    }
  }

  /// Includes alerts for this admin and university-wide alerts (admin_id is null), newest first.
  static Future<List<AdminNotificationModel>> getNotifications({
    required String univerityId,
    required String adminId,
    int limit = 50,
  }) async {
    try {
      final response = await SupabaseService.from(Tables.adminNotifications)
          .select()
          .eq('university_id', univerityId)
          .or('admin_id.is.null,admin_id.eq.$adminId')
          .order('created_at', ascending: false)
          .limit(limit);

      return (response as List)
          .map(
            (e) => AdminNotificationModel.fromJson(e as Map<String, dynamic>),
          )
          .toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    } catch (e) {
      throw NetworkException.serverError(e.toString());
    }
  }

  static Future<void> markAsRead({required String notificationId}) async {
    try {
      await SupabaseService.from(Tables.adminNotifications)
          .update({
            'is_read': true,
            'read_at': DateTime.now().toIso8601String(),
          })
          .eq('id', notificationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    } catch (e) {
      throw NetworkException.serverError(e.toString());
    }
  }

  static Future<void> markAllAsRead({
    required String univerityId,
    required String adminId,
  }) async {
    try {
      await SupabaseService.from(Tables.adminNotifications)
          .update({
            'is_read': true,
            'read_at': DateTime.now().toIso8601String(),
          })
          .eq('university_id', univerityId)
          .eq('is_read', false)
          .or('admin_id.is.null,admin_id.eq.$adminId');
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    } catch (e) {
      throw NetworkException.serverError(e.toString());
    }
  }

  /// Only super admins should be allowed to delete notifications.
  static Future<void> deleteNotification({
    required String notificationId,
  }) async {
    try {
      await SupabaseService.from(
        Tables.adminNotifications,
      ).delete().eq('id', notificationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    } catch (e) {
      throw NetworkException.serverError(e.toString());
    }
  }
}
