library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../providers/profile_provider.dart';
import '../providers/participation_provider.dart';
import '../../event/models/event_registration_model.dart';
import '../../badges/models/badge_model.dart';

class ParticipationSummaryScreen extends ConsumerWidget {
  const ParticipationSummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).profile;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final border = BorderSide(
      color: isDark ? AppColors.dividerDark : AppColors.grey,
      width: 1,
    );

    if (profile == null) {
      return Scaffold(
        appBar: _buildAppBar(context),
        body: const Center(
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            color: AppColors.brand,
          ),
        ),
      );
    }

    final summaryAsync = ref.watch(
      participationSummaryProvider(profile.profileId),
    );

    return Scaffold(
      appBar: _buildAppBar(context),
      body: summaryAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            color: AppColors.brand,
          ),
        ),
        error: (e, _) => Center(
          child: Text(
            'Failed to load portfolio',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
        ),
        data: (summary) => _PortfolioBody(
          profile: profile,
          summary: summary,
          border: border,
          isDark: isDark,
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: const Text('Portfolio'),
    );
  }
}

// ─── Body ────────────────────────────────────────────────────────────────────

class _PortfolioBody extends StatelessWidget {
  const _PortfolioBody({
    required this.profile,
    required this.summary,
    required this.border,
    required this.isDark,
  });

  final dynamic profile;
  final ParticipationSummary summary;
  final BorderSide border;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // ── Identity strip ───────────────────────────────────────────────
        _IdentityStrip(profile: profile, border: border),

        // ── Stats grid ──────────────────────────────────────────────────
        _StatsGrid(summary: summary, border: border),

        const SizedBox(height: 32),

        // ── Badges ──────────────────────────────────────────────────────
        if (summary.badgesEarned.isNotEmpty) ...[
          _SectionLabel(label: 'Badges', count: summary.badgesEarned.length),
          _BadgesRow(badges: summary.badgesEarned, border: border),
          const SizedBox(height: 32),
        ],

        // ── Activity ────────────────────────────────────────────────────
        _SectionLabel(
          label: 'Activity',
          count: summary.registrations.length,
        ),
        const SizedBox(height: 12),
        if (summary.registrations.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Text(
              'No events attended yet.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          )
        else
          _ActivityList(registrations: summary.registrations, border: border),

        const SizedBox(height: 48),
      ],
    );
  }
}

// ─── Identity strip ──────────────────────────────────────────────────────────

class _IdentityStrip extends StatelessWidget {
  const _IdentityStrip({required this.profile, required this.border});

  final dynamic profile;
  final BorderSide border;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sub = <String>[];
    if (profile.faculty != null) sub.add(profile.faculty!);
    if (profile.programme != null) sub.add(profile.programme!);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        border: Border(bottom: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            profile.fullName,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          if (sub.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              sub.join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            profile.studentId.isNotEmpty ? profile.studentId : profile.email,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.greyDark,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stats grid ──────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.summary, required this.border});

  final ParticipationSummary summary;
  final BorderSide border;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final cells = [
      _StatCell(
        value: '${summary.eventsAttended}',
        label: 'EVENTS',
        accent: false,
      ),
      _StatCell(
        value: '${summary.volunteerHours}h',
        label: 'VOL. HOURS',
        accent: true,
      ),
      _StatCell(
        value: '${summary.clubsJoined}',
        label: 'CLUBS',
        accent: false,
      ),
    ];

    return Container(
      decoration: BoxDecoration(border: Border(bottom: border)),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < cells.length; i++) ...[
              Expanded(child: cells[i]),
              if (i < cells.length - 1) VerticalDivider(width: 1, color: border.color),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.value,
    required this.label,
    required this.accent,
  });

  final String value;
  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -1,
              color: accent ? AppColors.brand : null,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.greyDark,
              letterSpacing: 1.2,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─── Section label ───────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
      child: Row(
        children: [
          Text(
            label.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$count',
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.greyDark,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Badges row ──────────────────────────────────────────────────────────────

class _BadgesRow extends StatelessWidget {
  const _BadgesRow({required this.badges, required this.border});

  final List<EarnedBadgeModel> badges;
  final BorderSide border;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 12, left: 24, right: 24),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: badges.map((eb) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              border: Border.all(color: border.color),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.workspace_premium, size: 12, color: AppColors.award),
                const SizedBox(width: 5),
                Text(
                  eb.badgeName ?? 'Badge',
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 0.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Activity list ───────────────────────────────────────────────────────────

class _ActivityList extends StatelessWidget {
  const _ActivityList({required this.registrations, required this.border});

  final List<EventRegistrationModel> registrations;
  final BorderSide border;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(top: border),
      ),
      child: Column(
        children: registrations
            .map((reg) => _ActivityRow(registration: reg, border: border))
            .toList(),
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.registration, required this.border});

  final EventRegistrationModel registration;
  final BorderSide border;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isVolunteer = registration.eventType == 'volunteer';
    final date = registration.checkedInAt ?? registration.registeredAt;

    return Container(
      decoration: BoxDecoration(border: Border(bottom: border)),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          // Date column
          SizedBox(
            width: 48,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('d').format(date.toLocal()),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  DateFormat('MMM').format(date.toLocal()).toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Title + type
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  registration.eventTitle ?? 'Event',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (registration.clubName != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    registration.clubName!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Type pill
          if (isVolunteer)
            _TypePill(label: 'VOL', color: AppColors.brand, border: border)
          else
            _TypePill(label: 'EVENT', color: AppColors.greyDark, border: border),
        ],
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.color,
    required this.border,
  });

  final String label;
  final Color color;
  final BorderSide border;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(
          color: color == AppColors.brand
              ? AppColors.brand.withValues(alpha: 0.5)
              : border.color,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          letterSpacing: 0.8,
          fontSize: 10,
        ),
      ),
    );
  }
}
