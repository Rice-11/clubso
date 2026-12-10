library;

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthState, AuthChangeEvent;

import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../edge/tflite_moderator/moderator.dart';
import '../../../shared/auth/providers/auth_providers.dart';
import '../models/user_profile_model.dart';
import '../repositories/profile_repository.dart';

class ProfileState {
  const ProfileState({this.profile, this.isLoading = false, this.errorMessage});

  final UserProfileModel? profile;
  final bool isLoading;
  final String? errorMessage;

  ProfileState copyWith({
    UserProfileModel? profile,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProfileState(
      profile: profile ?? this.profile,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, ProfileState>(
  ProfileNotifier.new,
);

class ProfileNotifier extends Notifier<ProfileState> {
  ProfileRepository get _repo => ProfileRepository.instance;

  @override
  ProfileState build() {
    // Reload on sign-in and clear on sign-out so the next user doesn't see the previous person's data.
    ref.listen<AsyncValue<AuthState>>(authStateProvider, (_, next) {
      next.whenData((s) {
        if (s.event == AuthChangeEvent.signedIn) loadMyProfile();
        if (s.event == AuthChangeEvent.signedOut) state = const ProfileState();
      });
    });

    // Wait for Supabase to finish starting up before loading the profile.
    if (SupabaseService.isInitialized) {
      Future.microtask(loadMyProfile);
    } else {
      ref.listen<bool>(supabaseReadyProvider, (_, isReady) {
        if (isReady) Future.microtask(loadMyProfile);
      });
    }
    return const ProfileState(isLoading: true);
  }

  Future<void> loadMyProfile() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _repo.getMyProfile();
      state = state.copyWith(isLoading: false, profile: profile);
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load profile',
      );
    }
  }

  Future<bool> updateProfile({
    String? username,
    String? phoneNumber,
    String? bio,
    List<String>? interests,
    String? studentIdNumber,
    List<String>? skillTags,
    String? portfolioUrl,
    int? yearOfStudy,
    int? semester,
  }) async {
    final current = state.profile;
    if (current == null) return false;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      if (bio != null && bio.trim().isNotEmpty) {
        final modResult = await Moderator.moderateText(bio);
        if (!modResult.isApproved) {
          state = state.copyWith(
            isLoading: false,
            errorMessage:
                'Your bio couldn\'t be saved. Please review the content and try again.',
          );
          return false;
        }
      }

      final updated = await _repo.updateProfile(
        profileId: current.profileId,
        username: username,
        phoneNumber: phoneNumber,
        bio: bio,
        interests: interests,
        studentIdNumber: studentIdNumber,
        skillTags: skillTags,
        portfolioUrl: portfolioUrl,
        yearOfStudy: yearOfStudy,
        semester: semester,
      );
      state = state.copyWith(isLoading: false, profile: updated);
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  /// Uploads a new avatar and updates the image URL locally right away without refetching the whole profile.
  Future<bool> uploadAvatar({required File file}) async {
    final current = state.profile;
    if (current == null) return false;

    try {
      final newUrl = await _repo.uploadAvatar(
        profileId: current.profileId,
        file: file,
      );
      state = state.copyWith(
        profile: current.copyWith(avatarUrl: newUrl),
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(errorMessage: 'Avatar upload failed. Please try again.');
      return false;
    }
  }

  Future<bool> updateShowcaseBadges(List<String> badgeIds) async {
    final current = state.profile;
    if (current == null) return false;

    try {
      await _repo.updateShowcaseBadges(
        profileId: current.profileId,
        badgeIds: badgeIds,
      );
      state = state.copyWith(
        profile: current.copyWith(showcaseBadgeIds: badgeIds),
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> toggle2FA({required bool enabled}) async {
    final current = state.profile;
    if (current == null) return false;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.set2FAEnabled(profileId: current.profileId, enabled: enabled);
      state = state.copyWith(
        isLoading: false,
        profile: current.copyWith(is2FAEnabled: enabled),
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to update 2FA setting.',
      );
      return false;
    }
  }

  void setProfile(UserProfileModel profile) {
    state = state.copyWith(profile: profile);
  }

  /// Moves to the next semester, rolling over to the next academic year after semester 3.
  Future<void> advanceSemester() async {
    final profile = state.profile;
    if (profile == null) return;

    final currentSem = profile.semester ?? 1;
    final currentYear = profile.yearOfStudy ?? 1;

    final newSem = currentSem >= 3 ? 1 : currentSem + 1;
    final newYear = currentSem >= 3 ? currentYear + 1 : currentYear;

    await updateProfile(yearOfStudy: newYear, semester: newSem);
  }
}

final publicProfileProvider = FutureProvider.family<UserProfileModel, String>((
  ref,
  profileId,
) {
  return ProfileRepository.instance.getProfile(profileId);
});

final publicMembershipsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((ref, profileId) {
  return ProfileRepository.instance.getPublicMemberships(profileId);
});

final publicEventsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((ref, profileId) {
  return ProfileRepository.instance.getPublicEvents(profileId);
});
