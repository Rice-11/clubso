library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../models/club_membership_model.dart';
import '../models/club_model.dart';
import '../providers/providers.dart';
import '../../profile/providers/profile_provider.dart';

class ClubDashboardScreen extends ConsumerWidget {
  const ClubDashboardScreen({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubAsync = ref.watch(clubDetailProvider(clubId));
    final profile = ref.watch(profileProvider).profile;
    final theme = Theme.of(context);

    // Live membership fetch (autoDispose — always fresh on screen entry).
    final membershipAsync = profile != null
        ? ref.watch(
            clubMembershipProvider((
              clubId: clubId,
              profileId: profile.profileId,
            )),
          )
        : null;

    final currentRole = membershipAsync?.asData?.value?.role;
    final isPresident = currentRole == MembershipRole.president;

    return Scaffold(
      appBar: AppBar(title: const Text('Club Dashboard')),
      body: clubAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (e, _) => Center(
          child: Text('Failed to load club', style: theme.textTheme.bodyLarge),
        ),
        data: (club) {
          final liveScoreAsync = ref.watch(clubLiveHealthScoreProvider(clubId));
          final displayScore = liveScoreAsync.maybeWhen(
            data: (score) => score,
            orElse: () => club.healthScore,
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _HealthCard(score: displayScore),
              const SizedBox(height: 16),
              Text(
                'Management',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              _DashboardTile(
                icon: Icons.people_outlined,
                title: 'Members',
                subtitle: '${club.memberCount} active members',
                onTap: () => context.pushNamed(
                  RouteNames.clubMembers,
                  pathParameters: {'id': clubId},
                ),
              ),
              _DashboardTile(
                icon: Icons.assignment_outlined,
                title: 'Applications',
                subtitle: 'Review pending applications',
                onTap: () => context.pushNamed(
                  RouteNames.leaderApplications,
                  pathParameters: {'id': clubId},
                ),
              ),
              _DashboardTile(
                icon: Icons.folder_outlined,
                title: 'Documents',
                subtitle: 'Club constitution and reports',
                onTap: () => context.pushNamed(
                  RouteNames.clubDocuments,
                  pathParameters: {'id': clubId},
                ),
              ),
              _DashboardTile(
                icon: Icons.comment_outlined,
                title: 'Comment Moderation',
                subtitle: 'Review reported comments',
                onTap: () => context.pushNamed(
                  RouteNames.commentModeration,
                  pathParameters: {'id': clubId},
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Events',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              _DashboardTile(
                icon: Icons.event_note_outlined,
                title: 'Event Management',
                subtitle: 'Manage and create club events',
                onTap: () => context.pushNamed(
                  RouteNames.clubEvents,
                  pathParameters: {'id': clubId},
                ),
              ),
              _DashboardTile(
                icon: Icons.smart_toy_outlined,
                title: 'Event Planning Assistant',
                subtitle: 'Let AI help you organize your next event',
                onTap: () => context.pushNamed(
                  RouteNames.leaderAssistant,
                  pathParameters: {'id': clubId},
                ),
              ),
              // Transfer Leadership — president only.
              // Hidden once the leadership transfer is approved and role
              // changes to 'member' in the DB (autoDispose ensures fresh data).
              if (isPresident && club.status == ClubStatus.active) ...[
                const SizedBox(height: 16),
                Text(
                  'Leadership',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                _DashboardTile(
                  icon: Icons.swap_horiz,
                  title: 'Transfer Leadership',
                  subtitle: 'Transfer president role to another member',
                  onTap: () => context.pushNamed(
                    RouteNames.leadershipTransfer,
                    pathParameters: {'id': clubId},
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _HealthCard extends StatelessWidget {
  const _HealthCard({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final normalizedScore = score.clamp(0, 100);
    final color = score >= 70
        ? AppColors.success
        : score >= 40
        ? AppColors.warning
        : AppColors.danger;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: normalizedScore / 100,
                  strokeWidth: 6,
                  backgroundColor: color.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation(color),
                ),
                Text(
                  '$normalizedScore',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Club Health Score',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  score >= 70
                      ? 'Excellent — Keep it up!'
                      : score >= 40
                      ? 'Moderate — Host more events'
                      : 'Low — Needs attention',
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.brandLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.brandDark, size: 20),
        ),
        title: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.grey),
        onTap: onTap,
      ),
    );
  }
}
