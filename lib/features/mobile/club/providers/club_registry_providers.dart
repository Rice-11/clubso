import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/models/club_model.dart';
import 'package:clubso/core/models/membership_model.dart';
import 'package:clubso/core/services/supabase_service.dart';
import '../repositories/club_registry_service.dart';

final clubRegistryServiceProvider = Provider<ClubRegistryService>((ref) {
  return ClubRegistryService();
});

class ClubFilter {
  final String category;

  final String searchQuery;

  const ClubFilter({this.category = 'All', this.searchQuery = ''});

  ClubFilter copyWith({String? category, String? searchQuery}) {
    return ClubFilter(
      category: category ?? this.category,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class ClubFilterNotifier extends Notifier<ClubFilter> {
  @override
  ClubFilter build() => const ClubFilter();

  void setCategory(String category) {
    state = state.copyWith(category: category);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void reset() {
    state = const ClubFilter();
  }
}

final clubFilterProvider = NotifierProvider<ClubFilterNotifier, ClubFilter>(
  ClubFilterNotifier.new,
);

final clubCategories = ['All', ...ClubCategory.values.map((c) => c.label)];

final clubListProvider = FutureProvider<List<ClubModel>>((ref) async {
  final service = ref.watch(clubRegistryServiceProvider);
  return service.fetchClubs();
});

final filteredClubListProvider = Provider<AsyncValue<List<ClubModel>>>((ref) {
  final clubsAsync = ref.watch(clubListProvider);
  final filter = ref.watch(clubFilterProvider);

  return clubsAsync.when(
    data: (clubs) {
      var filtered = clubs;

      if (filter.category != 'All') {
        filtered = filtered
            .where((c) => c.category == filter.category)
            .toList();
      }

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

final membershipStatusProvider = FutureProvider.autoDispose
    .family<MembershipModel?, String>((ref, clubId) async {
      final user = SupabaseService.currentUser;
      if (user == null) return null;

      // Joins the profile table in one query to avoid an extra lookup.
      final response = await SupabaseService.from('club_memberships')
          .select('*, profile!inner(user_id)')
          .eq('club_id', clubId)
          .eq('profile.user_id', user.id)
          .maybeSingle();

      if (response == null) return null;
      return MembershipModel.fromJson(response);
    });

/// Looks up the current student's faculty so we can check if they can join
/// faculty-restricted academic clubs.
final currentStudentFacultyProvider = FutureProvider<String?>((ref) async {
  final user = SupabaseService.currentUser;
  if (user == null) return null;

  // Joins the profile table in one query to avoid an extra lookup.
  final response = await SupabaseService.from('student')
      .select('faculty_id, profile!inner(user_id)')
      .eq('profile.user_id', user.id)
      .maybeSingle();

  if (response == null) return null;
  return response['faculty_id'] as String?;
});
