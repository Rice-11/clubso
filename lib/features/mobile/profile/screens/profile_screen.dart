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
                label: const Text('Sign out'),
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
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, size: 22),
            onPressed: () => context.pushNamed(RouteNames.notifications),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _ProfileHeader(profile: profile),
          const SizedBox(height: 24),

          // ── Activity ─────────────────────────────────────────────────
          const _SectionLabel('Activity'),
          const SizedBox(height: 8),
          _MenuCard(
            children: [
              _MenuTile(
                icon: Icons.emoji_events_outlined,
                iconColor: AppColors.award,
                label: 'Portfolio',
                onTap: () => context.pushNamed(RouteNames.participationSummary),
              ),
              _MenuTile(
                icon: Icons.groups_outlined,
                label: 'Clubs',
                onTap: () => context.pushNamed(RouteNames.myClubs),
              ),
              _MenuTile(
                icon: Icons.calendar_today_outlined,
                label: 'Events',
                onTap: () => context.pushNamed(RouteNames.myEvents),
              ),
              _MenuTile(
                icon: Icons.assignment_outlined,
                label: 'Applications',
                onTap: () => context.pushNamed(RouteNames.myApplications),
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Tools ─────────────────────────────────────────────────────
          const _SectionLabel('Tools'),
          const SizedBox(height: 8),
          _MenuCard(
            children: [
              _MenuTile(
                icon: Icons.qr_code_2_outlined,
                label: 'QR code',
                onTap: () => context.pushNamed(RouteNames.digitalId),
              ),
              _MenuTile(
                icon: Icons.calendar_month_outlined,
                label: 'Timetable',
                onTap: () => context.pushNamed(RouteNames.timetable),
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Account ───────────────────────────────────────────────────
          const _SectionLabel('Account'),
          const SizedBox(height: 8),
          _MenuCard(
            children: [
              _MenuTile(
                icon: Icons.settings_outlined,
                label: 'Settings',
                onTap: () => context.pushNamed(RouteNames.settings),
                isLast: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Profile Header — tinted card with avatar, name, meta, and badge
// ═══════════════════════════════════════════════════════════════════════

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final UserProfileModel profile;

  String get _initials {
    final parts = profile.fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final academicLine = [
      if (profile.yearOfStudy != null) 'Year ${profile.yearOfStudy}',
      if (profile.semester != null) 'Sem ${profile.semester}',
    ].join(' · ');

    final universityLabel =
        profile.universityName?.isNotEmpty == true
            ? profile.universityName!
            : 'Verified student';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.brandLight.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Avatar + edit badge ───────────────────────────────────
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.brandLight,
                    child: profile.avatarUrl != null
                        ? ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: profile.avatarUrl!,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                              errorWidget:
                                  (_, _, _) => _InitialsText(_initials),
                            ),
                          )
                        : _InitialsText(_initials),
                  ),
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
              const SizedBox(width: 20),

              // ── Name + meta ───────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (profile.username != null &&
                        profile.username!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        '@${profile.username}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.brandDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    if (profile.faculty != null &&
                        profile.faculty!.isNotEmpty) ...[
                      Text(
                        profile.faculty!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                    ],
                    if (profile.programme != null &&
                        profile.programme!.isNotEmpty) ...[
                      Text(
                        profile.programme!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                    ],
                    if (academicLine.isNotEmpty)
                      Text(
                        academicLine,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),

          // ── Bio ───────────────────────────────────────────────────────
          if (profile.bio != null && profile.bio!.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              profile.bio!.trim(),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.black,
                height: 1.5,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          // ── University badge ──────────────────────────────────────────
          const SizedBox(height: 14),
          _VerifiedBadge(label: universityLabel),
        ],
      ),
    );
  }
}

class _InitialsText extends StatelessWidget {
  const _InitialsText(this.initials);
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Text(
      initials,
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.brandDark,
      ),
    );
  }
}

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.grey),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified_outlined, size: 13, color: AppColors.brand),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.black,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Section Label
// ═══════════════════════════════════════════════════════════════════════

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.greyDark,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Menu Card + Tile
// ═══════════════════════════════════════════════════════════════════════

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.grey),
        ),
        child: Column(children: children),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveIconColor = iconColor ?? AppColors.brandDark;
    final avatarBg =
        iconColor != null
            ? iconColor!.withValues(alpha: 0.12)
            : AppColors.brandLight;

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: avatarBg,
                  child: Icon(icon, size: 18, color: effectiveIconColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.greyDark,
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          const Divider(
            height: 1,
            indent: 64,
            endIndent: 0,
            color: AppColors.grey,
          ),
      ],
    );
  }
}
