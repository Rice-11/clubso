library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/badge_model.dart';
import '../repositories/badge_repository.dart';

final allBadgesProvider = FutureProvider<List<BadgeModel>>((ref) {
  return BadgeRepository.instance.getAllBadges();
});

final earnedBadgesProvider =
    FutureProvider.family<List<EarnedBadgeModel>, String>((ref, profileId) {
      return BadgeRepository.instance.getEarnedBadges(profileId);
    });

class AwardBadgeState {
  const AwardBadgeState({this.isLoading = false, this.errorMessage});

  final bool isLoading;
  final String? errorMessage;

  AwardBadgeState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AwardBadgeState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final awardBadgeProvider =
    NotifierProvider<AwardBadgeNotifier, AwardBadgeState>(
      AwardBadgeNotifier.new,
    );

class AwardBadgeNotifier extends Notifier<AwardBadgeState> {
  BadgeRepository get _repo => BadgeRepository.instance;

  @override
  AwardBadgeState build() => const AwardBadgeState();

  /// Awards a badge by name, skipping quietly if it isn't found or is already earned.
  Future<void> awardByName({
    required String profileId,
    required String badgeName,
    String? awardedForId,
    String? awardedForType,
  }) async {
    try {
      final badge = await _repo.getBadgeByName(badgeName);
      if (badge == null) return;

      await _repo.awardBadge(
        profileId: profileId,
        badgeId: badge.id,
        awardedForId: awardedForId,
        awardedForType: awardedForType,
      );
    } catch (_) {
      // Ignore badge errors so they don't block the user's main action.
    }
  }

  Future<void> award({
    required String profileId,
    required String badgeId,
    String? awardedForId,
    String? awardedForType,
  }) async {
    try {
      await _repo.awardBadge(
        profileId: profileId,
        badgeId: badgeId,
        awardedForId: awardedForId,
        awardedForType: awardedForType,
      );
    } catch (_) {
      // Ignore badge errors so they don't block the user's main action.
    }
  }
}
