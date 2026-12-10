import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/errors.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../../../../edge/tflite_moderator/moderator.dart';
import '../models/club_appeal_model.dart';
import '../models/club_application_model.dart';
import '../models/club_membership_model.dart';
import '../models/club_model.dart';
import '../repositories/club_repository.dart';

class DiscoverClubsState {
  const DiscoverClubsState({
    this.clubs = const [],
    this.isLoading = false,
    this.errorMessage,
    this.searchQuery = '',
    this.selectedCategory,
  });

  final List<ClubModel> clubs;
  final bool isLoading;
  final String? errorMessage;
  final String searchQuery;
  final String? selectedCategory;

  List<ClubModel> get filtered {
    if (searchQuery.isEmpty && selectedCategory == null) return clubs;
    return clubs.where((c) {
      final matchesQuery =
          searchQuery.isEmpty ||
          c.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
          (c.description.toLowerCase().contains(searchQuery.toLowerCase()));
      final matchesCategory =
          selectedCategory == null || c.category == selectedCategory;
      return matchesQuery && matchesCategory;
    }).toList();
  }

  DiscoverClubsState copyWith({
    List<ClubModel>? clubs,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? searchQuery,
    String? selectedCategory,
    bool clearCategory = false,
  }) {
    return DiscoverClubsState(
      clubs: clubs ?? this.clubs,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategory: clearCategory
          ? null
          : (selectedCategory ?? this.selectedCategory),
    );
  }
}

final discoverClubsProvider =
    NotifierProvider<DiscoverClubsNotifier, DiscoverClubsState>(
      DiscoverClubsNotifier.new,
    );

class DiscoverClubsNotifier extends Notifier<DiscoverClubsState> {
  ClubRepository get _repo => ClubRepository.instance;

  @override
  DiscoverClubsState build() => const DiscoverClubsState();

  Future<void> load(String universityId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final clubs = await _repo.getClubs(universityId: universityId);
      state = state.copyWith(isLoading: false, clubs: clubs);
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  void setSearchQuery(String query) =>
      state = state.copyWith(searchQuery: query);

  void setCategory(String? category) {
    if (category == null) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(selectedCategory: category);
    }
  }
}

final clubDetailProvider = FutureProvider.family<ClubModel, String>((
  ref,
  clubId,
) {
  return ClubRepository.instance.getClub(clubId);
});

/// Fetches the club's official and current-semester health scores.
final clubLiveHealthScoreProvider = FutureProvider.family<HealthScoreResult, String>((
  ref,
  clubId,
) {
  return ClubRepository.instance.getLiveClubHealth(clubId);
});

class MyClubsState {
  const MyClubsState({
    this.memberships = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<ClubMembershipModel> memberships;
  final bool isLoading;
  final String? errorMessage;

  MyClubsState copyWith({
    List<ClubMembershipModel>? memberships,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return MyClubsState(
      memberships: memberships ?? this.memberships,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final myClubsProvider = NotifierProvider<MyClubsNotifier, MyClubsState>(
  MyClubsNotifier.new,
);

class MyClubsNotifier extends Notifier<MyClubsState> {
  ClubRepository get _repo => ClubRepository.instance;

  @override
  MyClubsState build() => const MyClubsState();

  Future<void> load(String profileId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final memberships = await _repo.getMyMemberships(profileId);
      state = state.copyWith(isLoading: false, memberships: memberships);
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }
}

/// Active memberships used to show up to 3 club filter tabs on the feed.
final myActiveMembershipsProvider =
    FutureProvider.family<List<ClubMembershipModel>, String>((
      ref,
      profileId,
    ) async {
      final all = await ClubRepository.instance.getMyMemberships(profileId);
      return all.where((m) => m.status == MembershipStatus.active).toList();
    });

final myApplicationsProvider =
    FutureProvider.family<List<ClubApplicationModel>, String>(
      (ref, profileId) => ClubRepository.instance.getMyApplications(profileId),
    );

// Re-fetches the user's role each time a screen opens, so a demoted president
// does not keep seeing president-only buttons.
final clubMembershipProvider =
    FutureProvider.autoDispose.family<
      ClubMembershipModel?,
      ({String clubId, String profileId})
    >((ref, args) {
      return ClubRepository.instance.getMembership(
        clubId: args.clubId,
        profileId: args.profileId,
      );
    });

final clubMembershipAnyStatusProvider =
    FutureProvider.family<
      ClubMembershipModel?,
      ({String clubId, String profileId})
    >((ref, args) {
      return ClubRepository.instance.getMembershipAnyStatus(
        clubId: args.clubId,
        profileId: args.profileId,
      );
    });

final clubMembersProvider =
    FutureProvider.family<List<ClubMembershipModel>, String>((ref, clubId) {
      return ClubRepository.instance.getMembers(clubId);
    });

class LeaderApplicationsState {
  const LeaderApplicationsState({
    this.applications = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<ClubApplicationModel> applications;
  final bool isLoading;
  final String? errorMessage;

  LeaderApplicationsState copyWith({
    List<ClubApplicationModel>? applications,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return LeaderApplicationsState(
      applications: applications ?? this.applications,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final leaderApplicationsProvider =
    NotifierProvider<LeaderApplicationsNotifier, LeaderApplicationsState>(
      LeaderApplicationsNotifier.new,
    );

class LeaderApplicationsNotifier extends Notifier<LeaderApplicationsState> {
  ClubRepository get _repo => ClubRepository.instance;

  @override
  LeaderApplicationsState build() => const LeaderApplicationsState();

  Future<void> load(String clubId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final apps = await _repo.getPendingApplications(clubId);
      state = state.copyWith(isLoading: false, applications: apps);
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> approve(String applicationId) async {
    try {
      await _repo.reviewApplication(
        applicationId: applicationId,
        approved: true,
      );
      state = state.copyWith(
        applications: state.applications
            .where((a) => a.id != applicationId)
            .toList(),
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> reject(String applicationId, {String? reason}) async {
    try {
      await _repo.reviewApplication(
        applicationId: applicationId,
        approved: false,
        rejectionReason: reason,
      );
      state = state.copyWith(
        applications: state.applications
            .where((a) => a.id != applicationId)
            .toList(),
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return false;
    }
  }
}

final clubApplicationForClubProvider =
    FutureProvider.family<
      ClubApplicationModel?,
      ({String clubId, String profileId})
    >((ref, args) {
      return ClubRepository.instance.getApplicationForClub(
        clubId: args.clubId,
        profileId: args.profileId,
      );
    });

final clubDocumentsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>(
      (ref, clubId) => ClubRepository.instance.getDocuments(clubId),
    );

class ClubApplyState {
  const ClubApplyState({
    this.isLoading = false,
    this.errorMessage,
    this.isSuccess = false,
  });

  final bool isLoading;
  final String? errorMessage;
  final bool isSuccess;

  ClubApplyState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool? isSuccess,
  }) {
    return ClubApplyState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

final clubApplyProvider = NotifierProvider<ClubApplyNotifier, ClubApplyState>(
  ClubApplyNotifier.new,
);

class ClubApplyNotifier extends Notifier<ClubApplyState> {
  ClubRepository get _repo => ClubRepository.instance;

  @override
  ClubApplyState build() => const ClubApplyState();

  Future<bool> apply({
    required String clubId,
    required String profileId,
    String? reason,
    List<String>? skillTags,
    String? portfolioUrl,
    String? commitmentLevel,
    String? desiredRole,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      if (reason != null && reason.trim().isNotEmpty) {
        final modResult = await Moderator.moderateText(reason);
        if (!modResult.isApproved) {
          state = state.copyWith(
            isLoading: false,
            errorMessage:
                'Your application couldn\'t be submitted. Please review the reason field and try again.',
          );
          return false;
        }
      }

      await _repo.applyToClub(
        clubId: clubId,
        profileId: profileId,
        reason: reason,
        skillTags: skillTags,
        portfolioUrl: portfolioUrl,
        commitmentLevel: commitmentLevel,
        desiredRole: desiredRole,
      );
      state = state.copyWith(isLoading: false, isSuccess: true);
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }
}

final pendingAppealProvider =
    FutureProvider.family<
      ClubAppealModel?,
      ({String clubId, String profileId})
    >(
      (ref, args) => ClubRepository.instance.getPendingAppeal(
        clubId: args.clubId,
        profileId: args.profileId,
      ),
    );

class SuspensionAppealState {
  const SuspensionAppealState({
    this.isLoading = false,
    this.errorMessage,
    this.isSuccess = false,
  });

  final bool isLoading;
  final String? errorMessage;
  final bool isSuccess;

  SuspensionAppealState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool? isSuccess,
  }) {
    return SuspensionAppealState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

final suspensionAppealProvider =
    NotifierProvider<SuspensionAppealNotifier, SuspensionAppealState>(
      SuspensionAppealNotifier.new,
    );

class SuspensionAppealNotifier extends Notifier<SuspensionAppealState> {
  @override
  SuspensionAppealState build() => const SuspensionAppealState();

  Future<bool> submit({
    required String clubId,
    required String profileId,
    required String reason,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ClubRepository.instance.submitSuspensionAppeal(
        clubId: clubId,
        profileId: profileId,
        reason: reason,
      );
      state = state.copyWith(isLoading: false, isSuccess: true);
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }
}
