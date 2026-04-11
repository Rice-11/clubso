library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../edge/health_score/health_score_result.dart';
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
          final liveAsync = ref.watch(clubLiveHealthScoreProvider(clubId));
          final liveResult = liveAsync.asData?.value;
          final isClubActive = club.status == ClubStatus.active;

          if (!isClubActive) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _HealthCard(
                  result: liveResult,
                  fallbackScore: club.healthScore,
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.pause_circle_outline,
                            color: AppColors.warning,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Club Activities Suspended',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'This club is currently ${club.status.value}. Management actions are disabled until the club is active again.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _HealthCard(result: liveResult, fallbackScore: club.healthScore),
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
  const _HealthCard({this.result, required this.fallbackScore});

  /// Full result from the live RPC — null while loading or on error.
  final HealthScoreResult? result;

  /// Persisted score from the club row, used as fallback.
  final int fallbackScore;

  @override
  Widget build(BuildContext context) {
    final score = result?.score.round() ?? fallbackScore;
    final accentColor = score >= 70
        ? AppColors.success
        : score >= 40
        ? AppColors.warning
        : AppColors.danger;
    final scheme = Theme.of(context).colorScheme;
    final onSurface = scheme.onSurface;
    final dividerColor = scheme.outline.withValues(alpha: 0.1);
    final statusLabel =
        result?.status.label ??
        (score >= 70
            ? 'Healthy'
            : score >= 40
            ? 'At Risk'
            : 'Ghost');

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outline.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header row ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
            child: Row(
              children: [
                Text(
                  'Club Health Score',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: onSurface,
                  ),
                ),
                const Spacer(),
                // Status pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: accentColor,
                    ),
                  ),
                ),
                if (result != null) ...[
                  const SizedBox(width: 8),
                  Icon(
                    switch (result!.trend) {
                      HealthTrend.up => Icons.trending_up_rounded,
                      HealthTrend.down => Icons.trending_down_rounded,
                      HealthTrend.stable => Icons.trending_flat_rounded,
                    },
                    size: 16,
                    color: switch (result!.trend) {
                      HealthTrend.up => AppColors.success,
                      HealthTrend.down => AppColors.danger,
                      HealthTrend.stable => onSurface.withValues(alpha: 0.3),
                    },
                  ),
                ],
              ],
            ),
          ),

          Divider(height: 1, thickness: 1, color: dividerColor),

          // ── Score row ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: score / 100,
                        strokeWidth: 5,
                        strokeCap: StrokeCap.round,
                        backgroundColor: scheme.outline.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation(accentColor),
                      ),
                      Text(
                        '$score',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Official: $score / 100',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: onSurface,
                      ),
                    ),
                    if (result?.currentScore != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        'This semester: ${result!.currentDisplayScore}'
                        '  (${result!.scoreDeltaDisplay >= 0 ? '+' : ''}${result!.scoreDeltaDisplay})',
                        style: TextStyle(
                          fontSize: 12,
                          color: onSurface.withValues(alpha: 0.45),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 3),
                      Text(
                        score >= 70
                            ? 'Excellent — Keep it up!'
                            : score >= 40
                            ? 'Moderate — Host more events'
                            : 'Low — Needs attention',
                        style: TextStyle(
                          fontSize: 12,
                          color: onSurface.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // ── Pillar breakdown ───────────────────────────────────
          if (result != null) ...[
            Divider(height: 1, thickness: 1, color: dividerColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                children: [
                  _PillarRow(
                    icon: Icons.event_rounded,
                    label: 'Events',
                    current: result!.currentEventsCount,
                    target: HealthScoreResult.eventsTarget,
                    accentColor: accentColor,
                  ),
                  const SizedBox(height: 8),
                  _PillarRow(
                    icon: Icons.people_rounded,
                    label: 'Members',
                    current: result!.currentMembersCount,
                    target: HealthScoreResult.membersTarget,
                    accentColor: accentColor,
                  ),
                  const SizedBox(height: 8),
                  _PillarRow(
                    icon: Icons.article_rounded,
                    label: 'Posts',
                    current: result!.currentPostsCount,
                    target: HealthScoreResult.postsTarget,
                    accentColor: accentColor,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PillarRow extends StatelessWidget {
  const _PillarRow({
    required this.icon,
    required this.label,
    required this.current,
    required this.target,
    required this.accentColor,
  });

  final IconData icon;
  final String label;
  final int current;
  final int target;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final fraction = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final outline = Theme.of(context).colorScheme.outline;
    return Row(
      children: [
        Icon(icon, size: 12, color: onSurface.withValues(alpha: 0.35)),
        const SizedBox(width: 5),
        SizedBox(
          width: 52,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 4,
              backgroundColor: outline.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation(accentColor),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$current/$target',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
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
