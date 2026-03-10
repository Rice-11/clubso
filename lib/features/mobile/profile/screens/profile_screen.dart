library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/services/services.dart';
import '../../../../core/theme/theme.dart';
import '../models/user_profile_model.dart';
import '../providers/profile_provider.dart';
import '../../notification/providers/notification_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final theme = Theme.of(context);

    if (state.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final profile = state.profile;
    if (profile == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_off, size: 64, color: AppColors.grey),
              const SizedBox(height: 16),
              Text(
                'Profile not found',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Sign Out'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                ),
                onPressed: () async {
                  await SupabaseService.signOut();
                  if (context.mounted) context.goNamed(RouteNames.login);
                },
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Badge(
              label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
              isLabelVisible: unreadCount > 0,
              child: const Icon(Icons.notifications_outlined),
            ),
            onPressed: () => context.pushNamed(RouteNames.notifications),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          const SizedBox(height: 8),

          // ── User Card ──────────────────────────────────────────────
          _UserCard(profile: profile),
          const SizedBox(height: 16),

          // ── Achievements / Badge Showcase ───────────────────────────
          _AchievementsCard(profile: profile),
          const SizedBox(height: 8),

          // ── Action Tiles ───────────────────────────────────────────
          _ActionTile(
            icon: Icons.groups_outlined,
            label: 'My Clubs',
            onTap: () => context.pushNamed(RouteNames.myClubs),
          ),
          _ActionTile(
            icon: Icons.assignment_outlined,
            label: 'My Applications',
            onTap: () => context.pushNamed(RouteNames.myApplications),
          ),
          _ActionTile(
            icon: Icons.bar_chart,
            label: 'Participation Summary',
            onTap: () => context.pushNamed(RouteNames.participationSummary),
          ),
          _ActionTile(
            icon: Icons.qr_code,
            label: 'Digital ID',
            onTap: () => context.pushNamed(RouteNames.digitalId),
          ),
          _ActionTile(
            icon: Icons.smart_toy_outlined,
            label: 'CLUBSO Assistant',
            onTap: () => context.pushNamed(RouteNames.aiAssistant),
          ),
          _NotificationsTile(
            unreadCount: unreadCount,
            onTap: () => context.pushNamed(RouteNames.notifications),
          ),

          // ── Settings ───────────────────────────────────────────────
          _ActionTile(
            icon: Icons.settings_outlined,
            label: 'Settings',
            onTap: () => context.pushNamed(RouteNames.settings),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// User Card — profile picture left, info right
// ═══════════════════════════════════════════════════════════════════════

class _UserCard extends StatelessWidget {
  const _UserCard({required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      color: AppColors.grey.withValues(alpha: 0.5),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // ── Avatar ──────────────────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 80,
                height: 80,
                child: profile.avatarUrl != null
                    ? CachedNetworkImage(
                        imageUrl: profile.avatarUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => Container(
                          color: AppColors.brand,
                          child: Center(
                            child: Text(
                              profile.fullName.isNotEmpty
                                  ? profile.fullName[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ),
                        errorWidget: (_, _, _) => _AvatarFallback(
                          letter: profile.fullName.isNotEmpty
                              ? profile.fullName[0].toUpperCase()
                              : '?',
                        ),
                      )
                    : _AvatarFallback(
                        letter: profile.fullName.isNotEmpty
                            ? profile.fullName[0].toUpperCase()
                            : '?',
                      ),
              ),
            ),
            const SizedBox(width: 14),

            // ── Info ────────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Real name
                  Text(
                    profile.fullName,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  // @username
                  if (profile.username != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      '@ ${profile.username}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  // Faculty
                  if (profile.faculty != null)
                    Text(
                      profile.faculty!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  // Programme (Field of Study)
                  if (profile.programme != null)
                    Text(
                      profile.programme!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  // Year of Study
                  if (profile.yearOfStudy != null)
                    Text(
                      'Year ${profile.yearOfStudy}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.letter});
  final String letter;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.brand,
      child: Center(
        child: Text(
          letter,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.white,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Achievements Card — badge showcase
// ═══════════════════════════════════════════════════════════════════════

class _AchievementsCard extends StatelessWidget {
  const _AchievementsCard({required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => context.pushNamed(RouteNames.myBadges),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
        color: AppColors.grey.withValues(alpha: 0.5),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                Icons.emoji_events_outlined,
                color: AppColors.award,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Achievements',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (profile.showcaseBadgeIds.isNotEmpty)
                Text(
                  '${profile.showcaseBadgeIds.length} badge${profile.showcaseBadgeIds.length != 1 ? 's' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: AppColors.greyDark),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Action Tile
// ═══════════════════════════════════════════════════════════════════════

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.greyDark),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right, color: AppColors.greyDark),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

class _NotificationsTile extends StatelessWidget {
  const _NotificationsTile({required this.unreadCount, required this.onTap});

  final int unreadCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(
        Icons.notifications_outlined,
        color: AppColors.greyDark,
      ),
      title: const Text('Notifications'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (unreadCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.brand,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                unreadCount > 99 ? '99+' : '$unreadCount',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, color: AppColors.greyDark),
        ],
      ),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
