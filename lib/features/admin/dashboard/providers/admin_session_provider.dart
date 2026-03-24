/// Admin Session Provider — Multi-tenancy gateway.
///
/// Resolves the current admin's university association from the
/// dedicated `admin_user` table (id, profile_id, university_id).
///
/// This is the single source of truth for the admin's university_id.
/// All data-fetching providers in the admin dashboard depend on this
/// to scope their queries to the correct campus.
///
/// Loading hierarchy:
///   1. Fetch profile_id from `profile` WHERE user_id = auth.uid
///   2. Fetch university_id from `admin_user` WHERE profile_id = profile_id
///   3. Return AdminSession with both IDs
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';

// ════════════════════════════════════════════════════════════════
// Model
// ════════════════════════════════════════════════════════════════

/// Holds the resolved admin identity for the current session.
class AdminSession {
  const AdminSession({
    required this.profileId,
    required this.universityId,
  });

  /// `profile.id` — used for authoring posts and audit entries.
  final String profileId;

  /// `admin_user.university_id` — used to scope all data queries.
  final String universityId;
}

// ════════════════════════════════════════════════════════════════
// Provider
// ════════════════════════════════════════════════════════════════

/// Resolves the current admin's [AdminSession] from the `admin_user` table.
///
/// Throws [StateError] if:
/// - The user is not authenticated.
/// - No profile row exists for the auth user.
/// - No `admin_user` row exists for this profile (not linked to a university).
final adminSessionProvider = FutureProvider<AdminSession>((ref) async {
  final userId = SupabaseService.currentUser?.id;
  if (userId == null) {
    throw StateError('Not authenticated. Sign in before accessing the dashboard.');
  }

  // Step 1: Resolve profile_id from the profile table.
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

  // Step 2: Resolve university_id from the admin_user table.
  // This is the authoritative source — no more .limit(1) hacks.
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

/// Convenience provider — extracts just the university_id string.
///
/// Throws if [adminSessionProvider] throws. All downstream providers
/// should watch this for the university_id to scope their queries.
final adminUniversityIdProvider = FutureProvider<String>((ref) async {
  final session = await ref.watch(adminSessionProvider.future);
  return session.universityId;
});
