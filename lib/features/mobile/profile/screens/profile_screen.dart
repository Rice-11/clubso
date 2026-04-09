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
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: AppColors.greyDark),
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _ProfileHeader(profile: profile),
          const SizedBox(height: 28),

          // ── Activity ─────────────────────────────────────────────────
          const _SectionLabel('Activity'),
          const SizedBox(height: 6),
          _Panel(
            children: [
              _NavRow(
                icon: Icons.emoji_events_outlined,
                iconColor: AppColors.award,
                label: 'Portfolio',
                onTap: () =>
                    context.pushNamed(RouteNames.participationSummary),
              ),
              _NavRow(
                icon: Icons.groups_outlined,
                label: 'Clubs',
                onTap: () => context.pushNamed(RouteNames.myClubs),
              ),
              _NavRow(
                icon: Icons.calendar_today_outlined,
                label: 'Events',
                onTap: () => context.pushNamed(RouteNames.myEvents),
              ),
              _NavRow(
                icon: Icons.assignment_outlined,
                label: 'Applications',
                onTap: () => context.pushNamed(RouteNames.myApplications),
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Tools ─────────────────────────────────────────────────────
          const _SectionLabel('Tools'),
          const SizedBox(height: 6),
          _Panel(
            children: [
              _NavRow(
                icon: Icons.qr_code_2_outlined,
                label: 'QR code',
                onTap: () => context.pushNamed(RouteNames.digitalId),
              ),
              _NavRow(
                icon: Icons.calendar_month_outlined,
                label: 'Timetable',
                onTap: () => context.pushNamed(RouteNames.timetable),
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Account ───────────────────────────────────────────────────
          const _SectionLabel('Account'),
          const SizedBox(height: 6),
          _Panel(
            children: [
              _NavRow(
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
// Profile Header — bare layout, no background card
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

    final meta = [
      if (profile.programme != null && profile.programme!.isNotEmpty)
        profile.programme!,
      if (profile.yearOfStudy != null && profile.semester != null)
        'Y${profile.yearOfStudy} S${profile.semester}'
      else if (profile.yearOfStudy != null)
        'Year ${profile.yearOfStudy}',
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ── Avatar + edit badge ─────────────────────────────────
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 40,
                  // Adapts to theme: dark in light mode, light in dark mode,
                  // so the avatar always contrasts with the scaffold.
                  backgroundColor:
                      Theme.of(context).colorScheme.onSurface,
                  child: profile.avatarUrl != null
                      ? ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: profile.avatarUrl!,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            errorWidget: (_, _, _) =>
                                _InitialsText(_initials),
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
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.grey),
                      ),
                      child: Icon(
                        Icons.edit,
                        size: 12,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 18),

            // ── Name + meta ─────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.fullName,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (profile.username != null &&
                      profile.username!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '@${profile.username}',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.greyDark),
                    ),
                  ],
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      meta,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.greyDark),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),

        // ── Bio ────────────────────────────────────────────────────────
        if (profile.bio != null && profile.bio!.trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            profile.bio!.trim(),
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
              height: 1.5,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],

        // ── University card ────────────────────────────────────────────
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.grey.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.greyDark.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              Image.asset(
                'assets/tarumt_logo.png',
                width: 36,
                height: 36,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  profile.universityName?.isNotEmpty == true
                      ? profile.universityName!
                      : 'Verified student',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
      style: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        // Inverts to contrast with the avatar background.
        color: Theme.of(context).colorScheme.surface,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Section label
// ═══════════════════════════════════════════════════════════════════════

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: AppColors.greyDark,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Panel — tight-radius bordered container (Vercel panel style)
// ═══════════════════════════════════════════════════════════════════════

class _Panel extends StatelessWidget {
  const _Panel({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.grey),
        ),
        child: Column(children: children),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Nav Row — bare icon + label + chevron, full-width divider
// ═══════════════════════════════════════════════════════════════════════

class _NavRow extends StatelessWidget {
  const _NavRow({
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

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: iconColor ?? AppColors.greyDark,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: AppColors.greyDark,
                ),
              ],
            ),
          ),
        ),
        if (!isLast)
          const Divider(height: 1, indent: 0, endIndent: 0, color: AppColors.grey),
      ],
    );
  }
}
