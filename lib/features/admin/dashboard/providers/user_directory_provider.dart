/// User Directory Provider — FR 3.1 (Admin Role Management).
///
/// Fetches the full user directory from the profile table and exposes
/// a mutation for promoting/revoking roles. Every role change is written
/// to the immutable audit trail (FR 1.3).
///
/// Sort state is managed by [userSortProvider] (a [NotifierProvider]).
/// [userDirectoryProvider] watches it, so changing sort automatically
/// triggers a fresh Supabase query — server-side .order() is applied
/// before .limit(), ensuring Supabase sorts the full dataset, not just
/// the page.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/supabase_service.dart';
import 'admin_session_provider.dart';

// ════════════════════════════════════════════════════════════════
// Lightweight display model
// ════════════════════════════════════════════════════════════════

/// Lightweight entry used only for the user-directory table view.
///
/// Deliberately separate from [ProfileModel] to avoid pulling in
/// fields not needed for this screen (avatar, phone, etc.).
class UserDirectoryEntry {
  const UserDirectoryEntry({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.email,
    required this.role,
    this.createdAt,
  });

  /// `profile.id` — used as the PK for Supabase updates.
  final String id;

  /// `profile.user_id` — auth user ID, used to detect self.
  final String userId;

  final String displayName;
  final String email;

  /// Raw role string: 'student' | 'club_admin' | 'super_admin'
  final String role;

  final DateTime? createdAt;

  factory UserDirectoryEntry.fromJson(Map<String, dynamic> json) {
    final fullName = json['full_name'] as String?;
    final email = (json['email'] as String?) ?? '';
    return UserDirectoryEntry(
      id: (json['id'] as String?) ?? '',
      userId: (json['user_id'] as String?) ?? '',
      displayName: (fullName != null && fullName.isNotEmpty) ? fullName : email,
      email: email,
      role: (json['role'] as String?) ?? 'student',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  UserDirectoryEntry copyWith({String? role}) {
    return UserDirectoryEntry(
      id: id,
      userId: userId,
      displayName: displayName,
      email: email,
      role: role ?? this.role,
      createdAt: createdAt,
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Role metadata helpers
// ════════════════════════════════════════════════════════════════

/// All assignable roles, ordered from least to most privileged.
const List<String> kAssignableRoles = ['student', 'club_admin', 'super_admin'];

/// Human-readable label for a role string.
String roleLabel(String role) {
  return switch (role) {
    'super_admin' => 'Super Admin',
    'club_admin'  => 'University Admin',
    'student'     => 'Student',
    _             => role,
  };
}

// ════════════════════════════════════════════════════════════════
// Sort state
// ════════════════════════════════════════════════════════════════

/// Columns the user directory can be sorted by.
enum SortColumn {
  name,
  role,
  joinedAt;

  /// The PostgreSQL column name used in the Supabase .order() call.
  ///
  /// Role sorting is NOT handled server-side — PostgreSQL would sort the raw
  /// strings alphabetically ('club_admin' < 'student' < 'super_admin'), which
  /// splits the two admin tiers with 'student' in the middle. Role sort is
  /// applied client-side by [_privilegeWeight] after the fetch instead.
  /// When [role] is active, the server orders by [created_at] as a stable
  /// fallback so the result set is deterministic.
  String get serverColumn => switch (this) {
    SortColumn.name     => 'full_name',
    SortColumn.role     => 'created_at', // stable fallback; re-sorted in provider
    SortColumn.joinedAt => 'created_at',
  };
}

/// Privilege weight for client-side role sorting.
///
/// Returns a comparable integer so admins are always adjacent:
/// ascending  → student (0) → club_admin (1) → super_admin (2)
/// descending → super_admin (2) → club_admin (1) → student (0)
int _privilegeWeight(String role) => switch (role) {
  'super_admin' => 2,
  'club_admin'  => 1,
  _             => 0, // student / unknown
};

/// Immutable sort configuration passed to [UserDirectoryService.fetchUsers].
class UserSortState {
  const UserSortState({
    this.column = SortColumn.joinedAt,
    this.ascending = false,
  });

  final SortColumn column;
  final bool ascending;

  UserSortState copyWith({SortColumn? column, bool? ascending}) {
    return UserSortState(
      column: column ?? this.column,
      ascending: ascending ?? this.ascending,
    );
  }
}

/// Notifier that holds and mutates [UserSortState].
class UserSortNotifier extends Notifier<UserSortState> {
  @override
  UserSortState build() => const UserSortState();

  /// Tap a column header:
  /// • same column → flip ascending/descending.
  /// • new column  → switch to it, default ascending.
  void sortBy(SortColumn column) {
    if (state.column == column) {
      state = state.copyWith(ascending: !state.ascending);
    } else {
      state = state.copyWith(column: column, ascending: true);
    }
  }
}

/// Provider for sort preferences. Watched by [userDirectoryProvider]
/// so any sort change automatically triggers a re-fetch.
final userSortProvider =
    NotifierProvider<UserSortNotifier, UserSortState>(UserSortNotifier.new);

// ════════════════════════════════════════════════════════════════
// Service
// ════════════════════════════════════════════════════════════════

/// Singleton service for user-directory read/write operations.
class UserDirectoryService {
  UserDirectoryService._();
  static final UserDirectoryService instance = UserDirectoryService._();

  // ── Fetch ──────────────────────────────────────────────────

  /// Fetches profiles belonging to [universityId] via the
  /// `get_university_users` RPC.
  ///
  /// The RPC performs a UNION of two joins:
  ///   • Students — profile ↔ student.profile_id WHERE university_id matches.
  ///   • Admins   — profile ↔ admin_user.profile_id WHERE university_id matches.
  ///
  /// This correctly handles both user types without relying on RLS (which is
  /// disabled during development). Sorting is applied client-side in the
  /// provider after the fetch because the RPC returns unordered rows and
  /// the dataset is small enough (≤1,000) to sort in Dart.
  Future<List<UserDirectoryEntry>> fetchUsers({
    required String universityId,
  }) async {
    try {
      final response = await SupabaseService.client.rpc(
        'get_university_users',
        params: {'p_uni_id': universityId},
      );

      return (response as List)
          .map((json) => UserDirectoryEntry.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to load users: ${e.message}');
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // ── Club Role Assignment ────────────────────────────────────

  /// Assigns (or updates) a user's role within a specific club.
  ///
  /// Upserts a [club_memberships] row for the given [profileId] + [clubId].
  /// If a membership already exists for this pair, its role is updated.
  /// If no membership exists, a new active membership is created.
  ///
  /// Writes an immutable audit log entry (FR 1.3) on every change.
  Future<void> assignClubRole({
    required String profileId,
    required String clubId,
    required String clubName,
    required String role,
  }) async {
    try {
      // club_memberships.student_id references student.id, not profile.id.
      // Look up the student row for this profile first.
      final studentRow = await SupabaseService.from(Tables.student)
          .select('id')
          .eq('profile_id', profileId)
          .maybeSingle();

      if (studentRow == null) {
        throw Exception(
          'No student record found for this user. '
          'Only users with a student profile can be assigned a club role.',
        );
      }

      final studentId = studentRow['id'] as String;

      await SupabaseService.from(Tables.clubMemberships).upsert(
        {
          'student_id': studentId,
          'profile_id': profileId,
          'club_id': clubId,
          'role': role,
          'status': 'active',
          'joined_at': DateTime.now().toIso8601String(),
        },
        onConflict: 'student_id,club_id',
      );
    } on PostgrestException catch (e) {
      throw Exception('Club role assignment failed: ${e.message}');
    } catch (e) {
      throw Exception(e.toString());
    }

    // Fire-and-forget audit entry (FR 1.3).
    AuditService.instance.logAction(
      action: 'CLUB_ROLE_ASSIGNED',
      entity: 'club_memberships',
      description:
          '[CLUB_ROLE_ASSIGNED] Admin assigned role "$role" '
          'in club "$clubName" to profile $profileId',
      metadata: {
        'profile_id': profileId,
        'club_id': clubId,
        'club_name': clubName,
        'role': role,
      },
    );
  }

  // ── Mutate ─────────────────────────────────────────────────

  /// Promotes or revokes a user's system role.
  ///
  /// Writes an immutable audit log entry (FR 1.3) on every change.
  Future<void> updateUserRole({
    required String profileId,
    required String previousRole,
    required String newRole,
  }) async {
    if (previousRole == newRole) return;

    try {
      await SupabaseService.from(Tables.profile)
          .update({'role': newRole})
          .eq('id', profileId);
    } on PostgrestException catch (e) {
      throw Exception('Role update failed: ${e.message}');
    } catch (e) {
      throw Exception(e.toString());
    }

    // Fire-and-forget audit entry — must never block the role change (FR 1.3).
    AuditService.instance.logAction(
      action: 'ROLE_CHANGE',
      entity: 'profile',
      description:
          '[ROLE_CHANGE] Role updated for profile $profileId: '
          '${roleLabel(previousRole)} → ${roleLabel(newRole)}',
      metadata: {
        'profile_id':    profileId,
        'previous_role': previousRole,
        'new_role':      newRole,
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Provider
// ════════════════════════════════════════════════════════════════

/// Fetches the university-scoped user directory via the
/// `get_university_users` RPC and applies the active sort client-side.
///
/// All three sort columns (name, role, joinedAt) are sorted in Dart because
/// the RPC returns unordered rows. The dataset is bounded to ≤1,000 rows so
/// client-side sort has negligible overhead.
///
/// Automatically re-fetches whenever [userSortProvider] or
/// [adminUniversityIdProvider] changes.
/// Invalidate this provider after a successful role change to reflect
/// the updated role without a full page reload.
final userDirectoryProvider =
    FutureProvider<List<UserDirectoryEntry>>((ref) async {
  final sort = ref.watch(userSortProvider);
  final universityId = await ref.watch(adminUniversityIdProvider.future);

  final users = await UserDirectoryService.instance.fetchUsers(
    universityId: universityId,
  );

  // All sorting is client-side — RPC returns unordered rows.
  final sorted = List.of(users);

  switch (sort.column) {
    case SortColumn.name:
      sorted.sort((a, b) {
        final cmp = a.displayName.toLowerCase().compareTo(
          b.displayName.toLowerCase(),
        );
        return sort.ascending ? cmp : -cmp;
      });
    case SortColumn.role:
      // Sort by privilege weight so both admin tiers stay adjacent —
      // alphabetical order ('club_admin' < 'student' < 'super_admin')
      // would put 'student' between the two admin tiers.
      sorted.sort((a, b) {
        final diff =
            _privilegeWeight(a.role).compareTo(_privilegeWeight(b.role));
        return sort.ascending ? diff : -diff;
      });
    case SortColumn.joinedAt:
      sorted.sort((a, b) {
        final aDate = a.createdAt ?? DateTime(0);
        final bDate = b.createdAt ?? DateTime(0);
        final cmp = aDate.compareTo(bDate);
        return sort.ascending ? cmp : -cmp;
      });
  }

  return sorted;
});
