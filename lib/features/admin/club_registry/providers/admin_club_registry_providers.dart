/// Admin Club Registry providers.
///
/// Keeps admin-facing club data scoped to the current admin university and
/// supports server-side windowing for large club registries.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/models/club_model.dart';
import '../../../../core/models/profile_model.dart';
import '../../../../core/services/supabase_service.dart';
import '../../dashboard/providers/admin_session_provider.dart';
import '../repositories/repositories.dart';

/// Singleton provider for [ClubRegistryService].
final clubRegistryServiceProvider = Provider<ClubRegistryService>((ref) {
  return ClubRegistryService();
});

/// Current admin's profile for RBAC checks.
///
/// Used to gate Super Admin actions like club registration.
final adminProfileProvider = FutureProvider<ProfileModel?>((ref) async {
  final user = SupabaseService.currentUser;
  if (user == null) return null;

  final response = await SupabaseService.from(
    Tables.profile,
  ).select().eq('user_id', user.id).maybeSingle();

  if (response == null) return null;
  return ProfileModel.fromJson(response);
});

/// Fetches all clubs in the current admin's university.
///
/// This provider is shared by admin workflows that need the full list (role
/// assignment, health cross-reference, report generation).
final adminClubListProvider = FutureProvider<List<ClubModel>>((ref) async {
  final universityId = await ref.watch(adminUniversityIdProvider.future);
  final service = ref.watch(clubRegistryServiceProvider);
  return service.fetchAllClubsForUniversity(universityId: universityId);
});

/// Server-side sort options for the club registry table.
enum AdminClubRegistrySort {
  nameAsc(sortBy: 'name', ascending: true),
  nameDesc(sortBy: 'name', ascending: false),
  newest(sortBy: 'created_at', ascending: false),
  oldest(sortBy: 'created_at', ascending: true),
  category(sortBy: 'category', ascending: true),
  status(sortBy: 'status', ascending: true);

  final String sortBy;
  final bool ascending;

  const AdminClubRegistrySort({required this.sortBy, required this.ascending});
}

/// Immutable query input for [adminClubRegistryPageProvider].
class AdminClubRegistryQuery {
  final int pageIndex;
  final int pageSize;
  final String searchQuery;
  final AdminClubRegistrySort sort;

  const AdminClubRegistryQuery({
    required this.pageIndex,
    required this.pageSize,
    required this.searchQuery,
    required this.sort,
  });

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AdminClubRegistryQuery &&
            other.pageIndex == pageIndex &&
            other.pageSize == pageSize &&
            other.searchQuery == searchQuery &&
            other.sort == sort);
  }

  @override
  int get hashCode => Object.hash(pageIndex, pageSize, searchQuery, sort);
}

/// Paginated response model for the registry list.
class AdminClubRegistryPage {
  final List<ClubModel> clubs;
  final int totalCount;
  final int pageIndex;
  final int pageSize;

  const AdminClubRegistryPage({
    required this.clubs,
    required this.totalCount,
    required this.pageIndex,
    required this.pageSize,
  });
}

/// Fetch one window of club registry rows from Supabase.
final adminClubRegistryPageProvider = FutureProvider.autoDispose
    .family<AdminClubRegistryPage, AdminClubRegistryQuery>((ref, query) async {
      final universityId = await ref.watch(adminUniversityIdProvider.future);
      final service = ref.watch(clubRegistryServiceProvider);
      final result = await service.fetchAdminClubsPage(
        universityId: universityId,
        pageIndex: query.pageIndex,
        pageSize: query.pageSize,
        searchQuery: query.searchQuery,
        sortBy: query.sort.sortBy,
        ascending: query.sort.ascending,
      );

      return AdminClubRegistryPage(
        clubs: result.clubs,
        totalCount: result.totalCount,
        pageIndex: query.pageIndex,
        pageSize: query.pageSize,
      );
    });
