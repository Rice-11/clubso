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

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileProvider);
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
        title: const Text(
          'PROFILE',
          style: TextStyle(letterSpacing: 2.5, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => context.pushNamed(RouteNames.notifications),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // ── Profile Header ────────────────────────────────────────────
          _ProfileHeader(profile: profile),
          const SizedBox(height: 28),

          // ── Menu Items ────────────────────────────────────────────────
          _MenuItem(
            icon: Icons.emoji_events_outlined,
            iconColor: AppColors.award,
            label: 'Portfolio',
            onTap: () => context.pushNamed(RouteNames.participationSummary),
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.groups_outlined,
            label: 'Clubs',
            onTap: () => context.pushNamed(RouteNames.myClubs),
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.calendar_today_outlined,
            label: 'Events',
            onTap: () => context.pushNamed(RouteNames.myEvents),
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.assignment_outlined,
            label: 'Applications',
            onTap: () => context.pushNamed(RouteNames.myApplications),
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.qr_code_2_outlined,
            label: 'QR code',
            onTap: () => context.pushNamed(RouteNames.digitalId),
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.calendar_month_outlined,
            label: 'My Timetable',
            onTap: () => context.pushNamed(RouteNames.timetable),
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.settings_outlined,
            label: 'Settings',
            onTap: () => context.pushNamed(RouteNames.settings),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Profile Header — avatar + info + university badge
// ═══════════════════════════════════════════════════════════════════════

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final parts = <String>[
      if (profile.faculty != null && profile.faculty!.isNotEmpty)
        profile.faculty!,
      if (profile.studentId.isNotEmpty) profile.studentId,
    ];
    final subtitle = parts.join(' | ');

    final displayUsername = profile.username ?? profile.fullName;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ── Avatar with edit badge ──────────────────────────────────
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.grey,
                child: profile.avatarUrl != null
                    ? ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: profile.avatarUrl!,
                          width: 88,
                          height: 88,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => _AvatarFallback(
                            letter: profile.fullName.isNotEmpty
                                ? profile.fullName[0].toUpperCase()
                                : '?',
                          ),
                        ),
                      )
                    : _AvatarFallback(
                        letter: profile.fullName.isNotEmpty
                            ? profile.fullName[0].toUpperCase()
                            : '?',
                      ),
              ),
              // Edit badge
              Positioned(
                bottom: 0,
                right: -2,
                child: GestureDetector(
                  onTap: () => context.pushNamed(RouteNames.editProfile),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.black,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.edit,
                      size: 13,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 18),

          // ── Text info ───────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // "realname" label
                Text(
                  'realname',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                // @username
                Text(
                  '@ $displayUsername',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                    height: 1.1,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ── University badge ────────────────────────────────────────
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shield_outlined,
              size: 22,
              color: AppColors.brand,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.letter});
  final String letter;

  @override
  Widget build(BuildContext context) {
    return Text(
      letter,
      style: const TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: AppColors.white,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Menu Item
// ═══════════════════════════════════════════════════════════════════════

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: iconColor ?? theme.colorScheme.onSurface,
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Text(label, style: theme.textTheme.bodyLarge),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: theme.colorScheme.onSurface,
            ),
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      indent: 24,
      endIndent: 24,
      color: AppColors.grey,
    );
  }
}
