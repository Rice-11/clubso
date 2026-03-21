library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/theme.dart';
import '../../badges/providers/badge_providers.dart';
import '../models/user_profile_model.dart';
import '../providers/profile_provider.dart';

// ── Design tokens ──────────────────────────────────────────────────────────
// Single horizontal padding used on EVERY element so nothing is ever off-axis.
const double _hPad = 20.0;

class PublicProfileScreen extends ConsumerWidget {
  const PublicProfileScreen({super.key, required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(publicProfileProvider(profileId));
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: profileAsync.when(
        loading: () => AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: theme.colorScheme.onSurface,
        ),
        error: (_, __) => AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: theme.colorScheme.onSurface,
        ),
        data: (profile) => AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: theme.colorScheme.onSurface,
          title: Text(
            profile.fullName,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
          centerTitle: true,
        ),
      ),
      body: profileAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppColors.brand)),
        error: (_, __) => _ErrorState(),
        data: (profile) => SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Identity block (name centred, avatar + handle row)
              _IdentityBlock(profile: profile),

              // Interests strip — only rendered when data exists
              if (profile.interests.isNotEmpty)
                _InterestsStrip(interests: profile.interests),

              // Academic info table (full-width rows + thin dividers)
              _InfoTable(profile: profile),

              // Active clubs
              _ClubsSection(profileId: profileId),

              // Events attended
              _EventsSection(profileId: profileId),

              // Showcase badges
              if (profile.showcaseBadgeIds.isNotEmpty)
                _BadgesSection(profileId: profileId),

              // Skills
              if (profile.skillTags.isNotEmpty)
                _SkillsSection(tags: profile.skillTags),

              // Portfolio link
              if (profile.portfolioUrl != null &&
                  profile.portfolioUrl!.isNotEmpty)
                _PortfolioSection(url: profile.portfolioUrl!),

              const SizedBox(height: 56),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Identity block ────────────────────────────────────────────────────────

class _IdentityBlock extends StatelessWidget {
  const _IdentityBlock({required this.profile});

  final UserProfileModel profile;

  String get _handle {
    if (profile.username != null && profile.username!.isNotEmpty) {
      return '@ ${profile.username}';
    }
    final slug =
        profile.fullName.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    return '@ $slug';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final subtitle = [
      if (profile.faculty != null && profile.faculty!.isNotEmpty)
        profile.faculty!,
      if (profile.studentId.isNotEmpty) profile.studentId,
    ].join(' | ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(_hPad, 8, _hPad, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar + handle
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _AvatarCircle(profile: profile),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _handle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.4,
                        height: 1.1,
                        color: theme.colorScheme.onSurface,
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
                    if (profile.bio != null &&
                        profile.bio!.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        profile.bio!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.5),
                          height: 1.45,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 36,
      backgroundColor: const Color(0xFFDADAD4),
      backgroundImage: profile.avatarUrl != null
          ? CachedNetworkImageProvider(profile.avatarUrl!)
          : null,
      child: profile.avatarUrl == null
          ? Text(
              profile.fullName.isNotEmpty
                  ? profile.fullName[0].toUpperCase()
                  : '?',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w500,
                color: Colors.black.withValues(alpha: 0.38),
              ),
            )
          : null,
    );
  }
}

// ─── Interests strip ───────────────────────────────────────────────────────

class _InterestsStrip extends StatelessWidget {
  const _InterestsStrip({required this.interests});

  final List<String> interests;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < interests.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '•',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.greyDark),
                    ),
                  ),
                Text(
                  interests[i],
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Info table ────────────────────────────────────────────────────────────
// No card container — plain rows with full-width hairline dividers.
// Label left (grey) | Value right (bold). Perfectly Vercel.

class _InfoTable extends StatelessWidget {
  const _InfoTable({required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final rows = <({String label, String value})>[];

    if (profile.faculty != null && profile.faculty!.isNotEmpty)
      rows.add((label: 'Faculty', value: profile.faculty!));
    if (profile.programme != null && profile.programme!.isNotEmpty)
      rows.add((label: 'Programme', value: profile.programme!));
    if (profile.yearOfStudy != null)
      rows.add((label: 'Year of Study', value: 'Year ${profile.yearOfStudy}'));
    if (profile.semester != null)
      rows.add((label: 'Semester', value: 'Semester ${profile.semester}'));
    if (profile.universityName != null && profile.universityName!.isNotEmpty)
      rows.add((label: 'University', value: profile.universityName!));
    rows.add((
      label: 'Member Since',
      value: DateFormat('MMMM yyyy').format(profile.createdAt),
    ));

    if (rows.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        _Hairline(),
        for (int i = 0; i < rows.length; i++) ...[
          _LabelValueRow(label: rows[i].label, value: rows[i].value),
          _Hairline(),
        ],
      ],
    );
  }
}

class _LabelValueRow extends StatelessWidget {
  const _LabelValueRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label — left, muted
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
              height: 1.3,
            ),
          ),
          const SizedBox(width: 16),
          // Value — right, bold
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
                height: 1.3,
              ),
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Section header ────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(_hPad, 36, _hPad, 16),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.1,
            ),
      ),
    );
  }
}

// ─── Active clubs ──────────────────────────────────────────────────────────

class _ClubsSection extends ConsumerWidget {
  const _ClubsSection({required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(publicMembershipsProvider(profileId));

    return async.when(
      loading: () => const _Loader(),
      error: (_, __) => const SizedBox.shrink(),
      data: (memberships) {
        if (memberships.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle(text: 'Active Clubs'),
            _Hairline(),
            for (int i = 0; i < memberships.length; i++) ...[
              _ClubRow(data: memberships[i]),
              // Inset divider aligns with text after avatar
              if (i < memberships.length - 1)
                _Hairline(indent: _hPad + 36 + 12),
            ],
            _Hairline(),
          ],
        );
      },
    );
  }
}

class _ClubRow extends StatelessWidget {
  const _ClubRow({required this.data});

  final Map<String, dynamic> data;

  String get _roleLabel => switch (data['role'] as String? ?? 'member') {
        'president' => 'President',
        'vice_president' => 'VP',
        'secretary' => 'Secretary',
        'treasurer' => 'Treasurer',
        'committee' => 'Committee',
        _ => 'Member',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final club = data['club'] as Map<String, dynamic>?;
    final name = club?['name'] as String? ?? 'Club';
    final logoUrl = club?['logo_url'] as String?;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: 13),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.brandLight,
            backgroundImage: logoUrl != null
                ? CachedNetworkImageProvider(logoUrl)
                : null,
            child: logoUrl == null
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.brandDark,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            _roleLabel,
            style:
                theme.textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
          ),
        ],
      ),
    );
  }
}

// ─── Events attended ───────────────────────────────────────────────────────

class _EventsSection extends ConsumerWidget {
  const _EventsSection({required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(publicEventsProvider(profileId));

    return async.when(
      loading: () => const _Loader(),
      error: (_, __) => const SizedBox.shrink(),
      data: (events) {
        if (events.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle(text: 'Events Attended'),
            _Hairline(),
            for (int i = 0; i < events.length; i++) ...[
              _EventRow(data: events[i]),
              if (i < events.length - 1)
                _Hairline(indent: _hPad + 36 + 12),
            ],
            _Hairline(),
          ],
        );
      },
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final event = data['event'] as Map<String, dynamic>?;
    final title = event?['title'] as String? ?? 'Event';
    final startStr = event?['start_time'] as String?;
    final start = startStr != null ? DateTime.tryParse(startStr) : null;
    final isVol = event?['event_type'] == 'volunteer';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: (isVol ? AppColors.success : AppColors.brand)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              isVol
                  ? Icons.volunteer_activism_outlined
                  : Icons.event_outlined,
              size: 17,
              color: isVol ? AppColors.success : AppColors.brand,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (start != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    DateFormat('d MMM yyyy').format(start.toLocal()),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: AppColors.greyDark),
                  ),
                ],
              ],
            ),
          ),
          if (isVol) ...[
            const SizedBox(width: 8),
            Text(
              'Volunteer',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.success,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Showcase badges ───────────────────────────────────────────────────────

class _BadgesSection extends ConsumerWidget {
  const _BadgesSection({required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(earnedBadgesProvider(profileId));
    final theme = Theme.of(context);

    return async.when(
      loading: () => const _Loader(),
      error: (_, __) => const SizedBox.shrink(),
      data: (badges) {
        if (badges.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle(text: 'Showcase Badges'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _hPad),
              child: Row(
                children: badges.take(3).map((b) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 20),
                    child: Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.award.withValues(alpha: 0.1),
                            border: Border.all(
                              color: AppColors.award.withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                          ),
                          child: b.badgeIconUrl != null
                              ? ClipOval(
                                  child: CachedNetworkImage(
                                    imageUrl: b.badgeIconUrl!,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : const Icon(Icons.star_rounded,
                                  color: AppColors.award, size: 24),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: 60,
                          child: Text(
                            b.badgeName ?? '',
                            style: theme.textTheme.labelSmall
                                ?.copyWith(color: AppColors.greyDark),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ─── Skills section ────────────────────────────────────────────────────────

class _SkillsSection extends StatelessWidget {
  const _SkillsSection({required this.tags});

  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(text: 'Skills'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _hPad),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: tags.map((tag) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.info.withValues(alpha: 0.35),
                  ),
                  borderRadius: BorderRadius.circular(20),
                  color: AppColors.info.withValues(alpha: 0.06),
                ),
                child: Text(
                  tag,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.info,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// ─── Portfolio section ─────────────────────────────────────────────────────

class _PortfolioSection extends StatelessWidget {
  const _PortfolioSection({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(_hPad, 24, _hPad, 0),
      child: GestureDetector(
        onTap: () async {
          final uri = Uri.tryParse(url);
          if (uri != null) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        child: Row(
          children: [
            const Icon(Icons.link_rounded, size: 16, color: AppColors.info),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                url,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.info,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.info,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Shared primitives ─────────────────────────────────────────────────────

/// Full-width hairline divider. [indent] shifts the start from the left.
class _Hairline extends StatelessWidget {
  const _Hairline({this.indent = 0});

  final double indent;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).brightness == Brightness.dark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE8E8E8);
    return Divider(height: 1, thickness: 0.5, indent: indent, color: color);
  }
}

class _Loader extends StatelessWidget {
  const _Loader();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(_hPad, 32, _hPad, 0),
      child: Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.brand,
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person_off_outlined, size: 48, color: AppColors.grey),
          const SizedBox(height: 12),
          Text(
            'Profile not found',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: AppColors.greyDark),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Go back'),
          ),
        ],
      ),
    );
  }
}
