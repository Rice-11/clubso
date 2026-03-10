library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../providers/profile_provider.dart';
import '../../badges/providers/badge_providers.dart';

class PublicProfileScreen extends ConsumerWidget {
  const PublicProfileScreen({super.key, required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(publicProfileProvider(profileId));
    final theme = Theme.of(context);

    return Scaffold(
      body: profileAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: AppColors.danger,
                size: 48,
              ),
              const SizedBox(height: 8),
              Text('Could not load profile', style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
        data: (profile) {
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: profile.avatarUrl != null
                      ? CachedNetworkImage(
                          imageUrl: profile.avatarUrl!,
                          fit: BoxFit.cover,
                          color: Colors.black38,
                          colorBlendMode: BlendMode.darken,
                        )
                      : Container(color: AppColors.brand),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor: AppColors.brandLight,
                            backgroundImage: profile.avatarUrl != null
                                ? CachedNetworkImageProvider(profile.avatarUrl!)
                                : null,
                            child: profile.avatarUrl == null
                                ? Text(
                                    profile.fullName.isNotEmpty
                                        ? profile.fullName[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.white,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.fullName,
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                if (profile.studentId.isNotEmpty)
                                  Text(
                                    profile.studentId,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.greyDark,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (profile.bio != null && profile.bio!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(profile.bio!, style: theme.textTheme.bodyMedium),
                      ],
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (profile.faculty != null)
                            _InfoChip(
                              icon: Icons.school_outlined,
                              label: profile.faculty!,
                            ),
                          if (profile.programme != null)
                            _InfoChip(
                              icon: Icons.book_outlined,
                              label: profile.programme!,
                            ),
                          if (profile.yearOfStudy != null)
                            _InfoChip(
                              icon: Icons.calendar_today_outlined,
                              label: 'Year ${profile.yearOfStudy}',
                            ),
                        ],
                      ),
                      if (profile.showcaseBadgeIds.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          'Showcase Badges',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _ShowcaseBadges(profileId: profileId),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 14, color: AppColors.brandDark),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12, color: AppColors.brandDark),
      ),
      backgroundColor: AppColors.brandLight,
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

class _ShowcaseBadges extends ConsumerWidget {
  const _ShowcaseBadges({required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badgesAsync = ref.watch(earnedBadgesProvider(profileId));
    return badgesAsync.when(
      loading: () => const SizedBox(
        height: 40,
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.brand,
            strokeWidth: 2,
          ),
        ),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (badges) {
        if (badges.isEmpty) return const SizedBox.shrink();
        return Row(
          children: badges.take(3).map((b) {
            return Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Tooltip(
                message: b.badgeName ?? '',
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.award.withValues(alpha: 0.15),
                  child: b.badgeIconUrl != null
                      ? CachedNetworkImage(
                          imageUrl: b.badgeIconUrl!,
                          width: 32,
                          height: 32,
                        )
                      : const Icon(Icons.star, color: AppColors.award),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
