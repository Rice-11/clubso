/// Badge state management for CLUBSO mobile app.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/badge_model.dart';
import '../repositories/badge_repository.dart';

// ─────────────────────────────────────────
// All badge definitions
// ─────────────────────────────────────────

final allBadgesProvider = FutureProvider<List<BadgeModel>>((ref) {
  return BadgeRepository.instance.getAllBadges();
});

// ─────────────────────────────────────────
// Earned badges for a profile
// ─────────────────────────────────────────

final earnedBadgesProvider =
    FutureProvider.family<List<EarnedBadgeModel>, String>((ref, profileId) {
      return BadgeRepository.instance.getEarnedBadges(profileId);
    });

// ─────────────────────────────────────────
// Award badge (action provider)
// ─────────────────────────────────────────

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

  /// Awards a badge by [badgeName] to [profileId].
  ///
  /// Silently no-ops if the badge definition is not found or already earned.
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
      // Badge awarding is non-critical; don't propagate errors
    }
  }

  /// Awards a badge by [badgeId] directly.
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
      // Non-critical
    }
  }
}
