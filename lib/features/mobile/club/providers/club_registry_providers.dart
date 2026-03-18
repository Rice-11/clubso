/// Club Registry Providers for CLUBSO.
///
/// Riverpod providers for the Club Registry & Directory (FR 2.0).
/// Manages reactive state for club listing, filtering, and membership.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/constants/supabase_constants.dart';
import 'package:clubso/core/models/club_model.dart';
import 'package:clubso/core/models/membership_model.dart';
import 'package:clubso/core/models/profile_model.dart';
import 'package:clubso/core/services/supabase_service.dart';
import '../repositories/club_registry_service.dart';

// ============================================================
// Service Provider
// ============================================================

/// Singleton provider for [ClubRegistryService].
final clubRegistryServiceProvider = Provider<ClubRegistryService>((ref) {
  return ClubRegistryService();
});

// ============================================================
// Filter State
// ============================================================

/// Filter model for the club directory.
class ClubFilter {
  /// Selected category chip: 'All', 'Academic', 'Sports', 'Arts', etc.
  final String category;

  /// Search query text.
  final String searchQuery;

  const ClubFilter({this.category = 'All', this.searchQuery = ''});

  ClubFilter copyWith({String? category, String? searchQuery}) {
    return ClubFilter(
      category: category ?? this.category,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

/// Notifier for club filter state (Riverpod v3 compatible).
class ClubFilterNotifier extends Notifier<ClubFilter> {
  @override
  ClubFilter build() => const ClubFilter();

  /// Update the category filter.
  void setCategory(String category) {
    state = state.copyWith(category: category);
  }

  /// Update the search query.
  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  /// Reset all filters to default.
  void reset() {
    state = const ClubFilter();
  }
}

/// Provider for the current filter state.
final clubFilterProvider = NotifierProvider<ClubFilterNotifier, ClubFilter>(
  ClubFilterNotifier.new,
);

/// Available category chips for the UI.
final clubCategories = [
  'All',
  ...ClubCategory.values.map((c) => c.label),
];

// ============================================================
// Club List Providers
// ============================================================

/// Fetches all active clubs from Supabase.
///
/// This is the base provider — [filteredClubListProvider] further
/// filters the results based on [clubFilterProvider].
final clubListProvider = FutureProvider<List<ClubModel>>((ref) async {
  final service = ref.watch(clubRegistryServiceProvider);
  return service.fetchClubs();
});

/// Derived provider that applies filter + search to the club list.
///
/// Reacts to changes in both [clubListProvider] and [clubFilterProvider].
final filteredClubListProvider = Provider<AsyncValue<List<ClubModel>>>((ref) {
  final clubsAsync = ref.watch(clubListProvider);
  final filter = ref.watch(clubFilterProvider);

  return clubsAsync.when(
    data: (clubs) {
      var filtered = clubs;

      // Filter by category
      if (filter.category != 'All') {
        filtered = filtered
            .where((c) => c.category == filter.category)
            .toList();
      }

      // Filter by search query
      if (filter.searchQuery.isNotEmpty) {
        final query = filter.searchQuery.toLowerCase();
        filtered = filtered
            .where((c) => c.name.toLowerCase().contains(query))
            .toList();
      }

      return AsyncValue.data(filtered);
    },
    loading: () => const AsyncValue.loading(),
    error: (err, stack) => AsyncValue.error(err, stack),
  );
});

// ============================================================
// Club Detail Providers
// ============================================================

/// Club detail model combining club data with Exco members and member count.
class ClubDetail {
  final ClubModel club;
  final List<MembershipModel> excoMembers;
  final int memberCount;

  const ClubDetail({
    required this.club,
    required this.excoMembers,
    required this.memberCount,
  });
}

/// Fetches full club details including Exco members (used by ClubProfileScreen).
final clubRegistryDetailProvider = FutureProvider.autoDispose.family<ClubDetail?, String>((
  ref,
  clubId,
) async {
  final service = ref.watch(clubRegistryServiceProvider);

  final club = await service.fetchClubDetail(clubId);
  if (club == null) return null;

  // Fetch Exco members and count in parallel
  final results = await Future.wait([
    service.fetchExcoMembers(clubId),
    service.fetchMemberCount(clubId),
  ]);

  return ClubDetail(
    club: club,
    excoMembers: results[0] as List<MembershipModel>,
    memberCount: results[1] as int,
  );
});

// ============================================================
// Membership Providers
// ============================================================

/// Checks the current user's membership status for a specific club.
///
/// Returns `null` if the user is not a member.
///
/// Optimised (Phase 2): collapses the previous two-step pattern
/// (profile lookup → getMembership call) into a single PostgREST
/// embedded query — halves the network round-trips.
final membershipStatusProvider =
    FutureProvider.autoDispose.family<MembershipModel?, String>((ref, clubId) async {
      final user = SupabaseService.currentUser;
      if (user == null) return null;

      // Single embedded query: club_memberships ← profile (FK) filtered by
      // auth user_id. Avoids a separate SELECT on the profile table.
      final response = await SupabaseService.from('club_memberships')
          .select('*, profile!inner(user_id)')
          .eq('club_id', clubId)
          .eq('profile.user_id', user.id)
          .maybeSingle();

      if (response == null) return null;
      return MembershipModel.fromJson(response);
    });

/// Fetches the current student's faculty from the `student` table.
///
/// Used for Academic Integrity validation.
///
/// Optimised (Phase 2): single embedded query replaces the previous
/// two-step profile lookup + separate student fetch.
final currentStudentFacultyProvider = FutureProvider<String?>((ref) async {
  final user = SupabaseService.currentUser;
  if (user == null) return null;

  // Embedded query: student ← profile (FK) filtered by auth user_id.
  // Returns faculty_id without a separate profile round-trip.
  final response = await SupabaseService.from('student')
      .select('faculty_id, profile!inner(user_id)')
      .eq('profile.user_id', user.id)
      .maybeSingle();

  if (response == null) return null;
  return response['faculty_id'] as String?;
});

// ============================================================
// Admin Providers
// ============================================================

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

/// Fetches all clubs (any status) for the admin dashboard.
final adminClubListProvider = FutureProvider<List<ClubModel>>((ref) async {
  final service = ref.watch(clubRegistryServiceProvider);
  return service.fetchAllClubs();
});
