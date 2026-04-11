/// Club Health Operations Screen.
///
/// Enterprise list view of at-risk clubs with filter chips, rich data-density
/// cards (score ring + current target progress), and quick-action affordances.
/// The entire card is a clickable InkWell that routes to the club action page.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../providers/club_health_providers.dart';

// ── Filter enum (local state only) ───────────────────────────────────────────

enum _HealthFilter { all, healthy, atRisk, ghost }

extension _HealthFilterExt on _HealthFilter {
  String get label => switch (this) {
    _HealthFilter.all => 'All',
    _HealthFilter.healthy => 'Healthy',
    _HealthFilter.atRisk => 'At Risk',
    _HealthFilter.ghost => 'Ghost',
  };

  bool matches(HealthStatus status) => switch (this) {
    _HealthFilter.all => true,
    _HealthFilter.healthy => status == HealthStatus.healthy,
    _HealthFilter.atRisk => status == HealthStatus.atRisk,
    _HealthFilter.ghost => status == HealthStatus.ghost,
  };
}

// ── Root screen ───────────────────────────────────────────────────────────────

/// Full-screen list of at-risk clubs with filter chips and rich cards.
class ClubHealthScreen extends ConsumerWidget {
  const ClubHealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(atRiskClubsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Analytics',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.goNamed(RouteNames.adminDashboard);
            }
          },
        ),
        title: const _ScreenTitle(),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(atRiskClubsProvider),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: asyncData.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: AppColors.danger),
              const SizedBox(height: 12),
              Text(
                'Failed to load club health data:\n$err',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => ref.invalidate(atRiskClubsProvider),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (clubs) => _ClubHealthList(clubs: clubs),
      ),
    );
  }
}

// ── App bar title ─────────────────────────────────────────────────────────────

class _ScreenTitle extends StatelessWidget {
  const _ScreenTitle();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Club Health Monitor',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        Text(
          'At-risk active clubs requiring recovery action',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}

// ── List view with filter chips ───────────────────────────────────────────────

class _ClubHealthList extends StatefulWidget {
  final List<AtRiskClubData> clubs;

  const _ClubHealthList({required this.clubs});

  @override
  State<_ClubHealthList> createState() => _ClubHealthListState();
}

class _ClubHealthListState extends State<_ClubHealthList> {
  _HealthFilter _activeFilter = _HealthFilter.all;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AtRiskClubData> get _filtered {
    var result = widget.clubs.where(
      (c) => _activeFilter.matches(c.healthResult.status),
    );
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((c) => c.club.name.toLowerCase().contains(q));
    }
    return result.toList()
      ..sort((a, b) => a.healthResult.score.compareTo(b.healthResult.score));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.clubs.isEmpty) {
      return _buildAllHealthy(context);
    }

    final ghostCount = widget.clubs
        .where((c) => c.healthResult.status == HealthStatus.ghost)
        .length;
    final atRiskCount = widget.clubs
        .where((c) => c.healthResult.status == HealthStatus.atRisk)
        .length;
    final filtered = _filtered;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Sticky header: summary chips + filter chips ─
        Container(
          color: Theme.of(context).colorScheme.surface,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryRow(context, ghostCount, atRiskCount),
              const SizedBox(height: 12),

              // ── Search field ────────────────────────────
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                decoration: InputDecoration(
                  hintText: 'Search clubs...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _HealthFilter.values.map((filter) {
                    final isSelected = _activeFilter == filter;
                    final chipColor = switch (filter) {
                      _HealthFilter.all => AppColors.greyDark,
                      _HealthFilter.healthy => AppColors.success,
                      _HealthFilter.atRisk => AppColors.warning,
                      _HealthFilter.ghost => AppColors.danger,
                    };
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(filter.label),
                        selected: isSelected,
                        onSelected: (_) =>
                            setState(() => _activeFilter = filter),
                        selectedColor: chipColor.withValues(alpha: 0.18),
                        checkmarkColor: chipColor,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? chipColor
                              : Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                        side: BorderSide(
                          color: isSelected
                              ? chipColor.withValues(alpha: 0.5)
                              : Theme.of(
                                  context,
                                ).colorScheme.outline.withValues(alpha: 0.2),
                        ),
                        backgroundColor: Theme.of(context).colorScheme.surface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 0,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        Divider(
          height: 1,
          thickness: 1,
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.08),
        ),

        // ── Responsive grid: 3-col desktop / 2-col tablet / 1-col mobile ─
        Expanded(
          child: filtered.isEmpty
              ? _buildFilterEmpty(context)
              : LayoutBuilder(
                  builder: (ctx, constraints) {
                    final cols = constraints.maxWidth >= 1100
                        ? 3
                        : constraints.maxWidth >= 700
                        ? 2
                        : 1;
                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 130,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) =>
                          _ClubHealthCard(club: filtered[i]),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(
    BuildContext context,
    int ghostCount,
    int atRiskCount,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        _SummaryChip(
          label: '${widget.clubs.length} clubs flagged',
          color: AppColors.danger,
          icon: Icons.flag_rounded,
        ),
        if (ghostCount > 0)
          _SummaryChip(
            label: '$ghostCount Ghost',
            color: AppColors.danger,
            icon: Icons.circle_outlined,
          ),
        if (atRiskCount > 0)
          _SummaryChip(
            label: '$atRiskCount At Risk',
            color: AppColors.warning,
            icon: Icons.warning_amber_rounded,
          ),
      ],
    );
  }

  Widget _buildFilterEmpty(BuildContext context) {
    final isHealthyFilter = _activeFilter == _HealthFilter.healthy;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isHealthyFilter
                  ? Icons.check_circle_outline_rounded
                  : Icons.filter_list_off_rounded,
              size: 48,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 14),
            Text(
              isHealthyFilter ? 'No healthy clubs in this view' : 'No results',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              isHealthyFilter
                  ? 'This screen shows at-risk & ghost clubs only.\n'
                        'Healthy clubs are visible on the Analytics dashboard.'
                  : 'No clubs match the selected filter.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllHealthy(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 56,
            color: AppColors.success,
          ),
          const SizedBox(height: 16),
          Text(
            'All clubs are healthy!',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'No at-risk or ghost clubs detected.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Rich club health card ─────────────────────────────────────────────────────

/// Clickable card navigating to the club action page.
///
/// Layout (three columns):
///   Left   — Circular score ring, colour-coded to health status
///   Middle — Club name + status badge + last active date
///   Right  — Current semester progress against targets (3/40/10)
///   Edge   — Static chevron hint (non-interactive)
class _ClubHealthCard extends StatelessWidget {
  final AtRiskClubData club;

  const _ClubHealthCard({required this.club});

  @override
  Widget build(BuildContext context) {
    final hr = club.healthResult;
    final scoreColor = _scoreColor(hr.status);
    final delta = hr.scoreDelta;
    final deltaText = '${delta > 0 ? '+' : ''}${delta.round()}';
    final deltaColor = switch (delta) {
      > 0 => AppColors.success,
      < 0 => AppColors.danger,
      _ => Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
    };
    final lastActive = club.lastEventDate != null
        ? _formatDate(club.lastEventDate!)
        : 'Unknown';

    final eventsCount = hr.displayEventsCount;
    final membersCount = hr.currentMembersCount;
    final postsCount = hr.currentPostsCount;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias, // InkWell ripple respects border radius
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scoreColor.withValues(alpha: 0.22)),
      ),
      child: InkWell(
        onTap: () => context.pushNamed(
          RouteNames.adminClubAction,
          pathParameters: {'id': hr.clubId},
        ),
        hoverColor: scoreColor.withValues(alpha: 0.05),
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── Left: score ring ───────────────────────
              _ScoreRing(
                score: hr.score,
                displayScore: hr.displayScore,
                color: scoreColor,
              ),

              const SizedBox(width: 16),

              // ── Middle: identity ───────────────────────
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Club name
                    Text(
                      hr.clubName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 5),
                    // Status badge + last active date
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scoreColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            hr.status.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: scoreColor,
                            ),
                          ),
                        ),
                        Text(
                          'Last active: $lastActive',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.45),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Prev ${hr.previousDisplayScore} · '
                      'Current ${hr.currentDisplayScore} · Δ $deltaText',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: deltaColor,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              // ── Right: current semester targets ─────────
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HealthFactor(
                      icon: Icons.event_rounded,
                      label: 'Events',
                      current: eventsCount,
                      target: HealthScoreResult.eventsTarget,
                      color: scoreColor,
                    ),
                    const SizedBox(height: 5),
                    _HealthFactor(
                      icon: Icons.people_rounded,
                      label: 'Members',
                      current: membersCount,
                      target: HealthScoreResult.membersTarget,
                      color: scoreColor,
                    ),
                    const SizedBox(height: 5),
                    _HealthFactor(
                      icon: Icons.article_rounded,
                      label: 'Posts',
                      current: postsCount,
                      target: HealthScoreResult.postsTarget,
                      color: scoreColor,
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 4),

              // ── Edge: static chevron hint (non-interactive) ─
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.25),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Color _scoreColor(HealthStatus status) => switch (status) {
    HealthStatus.healthy => AppColors.success,
    HealthStatus.atRisk => AppColors.warning,
    HealthStatus.ghost => AppColors.danger,
  };

  static String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

// ── Score ring ────────────────────────────────────────────────────────────────

class _ScoreRing extends StatelessWidget {
  final double score;
  final int displayScore;
  final Color color;

  const _ScoreRing({
    required this.score,
    required this.displayScore,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: (score / 100).clamp(0.0, 1.0),
            strokeWidth: 6.0,
            strokeCap: StrokeCap.round,
            backgroundColor: color.withValues(alpha: 0.12),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
          Text(
            '$displayScore',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Health factor row (label + mini bar + current/target) ─────────────────────

class _HealthFactor extends StatelessWidget {
  final IconData icon;
  final String label;
  final int current;
  final int target;
  final Color color;

  const _HealthFactor({
    required this.icon,
    required this.label,
    required this.current,
    required this.target,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;

    return Row(
      children: [
        Icon(icon, size: 11, color: color.withValues(alpha: 0.55)),
        const SizedBox(width: 4),
        SizedBox(
          width: 46,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 4,
              backgroundColor: color.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation<Color>(
                color.withValues(alpha: 0.65),
              ),
            ),
          ),
        ),
        const SizedBox(width: 5),
        SizedBox(
          width: 36,
          child: Text(
            '$current/$target',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color.withValues(alpha: 0.8),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Summary chip ──────────────────────────────────────────────────────────────

class _SummaryChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _SummaryChip({
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
