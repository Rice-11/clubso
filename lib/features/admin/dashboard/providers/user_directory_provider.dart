/// Loads the university's user list and lets admins update system or club roles.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/supabase_service.dart';
import 'admin_session_provider.dart';

/// Minimal user row for the directory table (avoids loading unused profile fields).
class UserDirectoryEntry {
  const UserDirectoryEntry({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.email,
    required this.role,
    this.createdAt,
  });

  /// Primary key in profile, used for database updates.
  final String id;

  /// Auth user ID, used to spot the signed-in admin.
  final String userId;

  final String displayName;
  final String email;

  /// 'student', 'club_admin', or 'super_admin'.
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

const List<String> kAssignableRoles = ['student', 'club_admin', 'super_admin'];

String roleLabel(String role) {
  return switch (role) {
    'super_admin' => 'Super Admin',
    'club_admin'  => 'University Admin',
    'student'     => 'Student',
    _             => role,
  };
}

enum SortColumn {
  name,
  role,
  joinedAt;

  /// Role strings sort wrong alphabetically ('club_admin' < 'student' < 'super_admin'),
  /// so role sorting is done in Dart while the server falls back to created_at.
  String get serverColumn => switch (this) {
    SortColumn.name     => 'full_name',
    SortColumn.role     => 'created_at',
    SortColumn.joinedAt => 'created_at',
  };
}

/// Numeric rank so admins stay grouped together when sorting by role.
int _privilegeWeight(String role) => switch (role) {
  'super_admin' => 2,
  'club_admin'  => 1,
  _             => 0,
};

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

class UserSortNotifier extends Notifier<UserSortState> {
  @override
  UserSortState build() => const UserSortState();

  void sortBy(SortColumn column) {
    if (state.column == column) {
      state = state.copyWith(ascending: !state.ascending);
    } else {
      state = state.copyWith(column: column, ascending: true);
    }
  }
}

final userSortProvider =
    NotifierProvider<UserSortNotifier, UserSortState>(UserSortNotifier.new);

class UserDirectoryService {
  UserDirectoryService._();
  static final UserDirectoryService instance = UserDirectoryService._();

  /// Fetches students and admins for [universityId] via an RPC that joins both tables without relying on RLS.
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

  Future<void> assignClubRole({
    required String profileId,
    required String clubId,
    required String clubName,
    required String role,
  }) async {
    try {
      // club_memberships links to student.id rather than profile.id, so look up the student row first.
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

/// Fetches university users and sorts them in Dart because the RPC returns unsorted rows.
final userDirectoryProvider =
    FutureProvider<List<UserDirectoryEntry>>((ref) async {
  final sort = ref.watch(userSortProvider);
  final universityId = await ref.watch(adminUniversityIdProvider.future);

  final users = await UserDirectoryService.instance.fetchUsers(
    universityId: universityId,
  );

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
      // Rank admins together instead of sorting role strings alphabetically.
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
