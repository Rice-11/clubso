library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../../club/models/club_membership_model.dart';
import '../../club/repositories/club_repository.dart';
import '../../profile/providers/profile_provider.dart';
import 'ai_assistant_screen.dart';
import 'leader_assistant_screen.dart';

final _myMembershipsForAiProvider =
    FutureProvider.family<List<ClubMembershipModel>, String>((ref, profileId) {
      return ClubRepository.instance.getMyMemberships(profileId);
    });

/// Selects which AI experience to load:
/// - President/VP: leader event-planning assistant
/// - Committee/member/student: student assistant
class RoleAwareAiScreen extends ConsumerWidget {
  const RoleAwareAiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(profileProvider);
    final profile = profileState.profile;

    if (profile == null) {
      if (profileState.isLoading) {
        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: AppColors.brand),
          ),
        );
      }
      return const AiAssistantScreen();
    }

    final membershipsAsync = ref.watch(
      _myMembershipsForAiProvider(profile.profileId),
    );

    return membershipsAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.brand)),
      ),
      error: (_, _) => const AiAssistantScreen(),
      data: (memberships) {
        ClubMembershipModel? presidentMembership;
        ClubMembershipModel? vicePresidentMembership;

        for (final membership in memberships) {
          if (membership.role == MembershipRole.president) {
            presidentMembership = membership;
            break;
          }
          if (vicePresidentMembership == null &&
              membership.role == MembershipRole.vicePresident) {
            vicePresidentMembership = membership;
          }
        }

        final leaderMembership = presidentMembership ?? vicePresidentMembership;
        if (leaderMembership != null) {
          return LeaderAssistantScreen(clubId: leaderMembership.clubId);
        }
        return const AiAssistantScreen();
      },
    );
  }
}
