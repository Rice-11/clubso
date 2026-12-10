/// Finds the signed-in admin's profile ID and university ID so all dashboard queries stay scoped to their campus.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';

class AdminSession {
  const AdminSession({
    required this.profileId,
    required this.universityId,
  });

  /// Used when authoring posts and audit logs.
  final String profileId;

  /// Used to filter dashboard queries to this admin's university.
  final String universityId;
}

final adminSessionProvider = FutureProvider<AdminSession>((ref) async {
  final userId = SupabaseService.currentUser?.id;
  if (userId == null) {
    throw StateError('Not authenticated. Sign in before accessing the dashboard.');
  }

  final profileRow = await SupabaseService.from(Tables.profile)
      .select('id')
      .eq('user_id', userId)
      .maybeSingle();

  if (profileRow == null) {
    throw StateError(
      'Admin profile not found. Ensure a profile row exists for this user.',
    );
  }
  final profileId = profileRow['id'] as String;

  final adminUserRow = await SupabaseService.from(Tables.adminUser)
      .select('university_id')
      .eq('profile_id', profileId)
      .maybeSingle();

  if (adminUserRow == null) {
    throw StateError(
      'Admin university not configured. '
      'Ensure an admin_user row exists for profile $profileId.',
    );
  }
  final universityId = adminUserRow['university_id'] as String;

  return AdminSession(profileId: profileId, universityId: universityId);
});

final adminUniversityIdProvider = FutureProvider<String>((ref) async {
  final session = await ref.watch(adminSessionProvider.future);
  return session.universityId;
});
