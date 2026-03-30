/// Club Health Monitor Screen (Sidebar Variant).
///
/// Displays only at-risk and ghost clubs requiring admin attention.
/// Consumed by [DashboardShell] as inline content for the clubHealth
/// sidebar destination. Cards are fully clickable — they push the
/// club action route via GoRouter.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../../../admin/analytics/providers/club_health_providers.dart';
import '../widgets/club_health_card.dart';

/// Club health monitoring screen (sidebar / inline variant).
///
/// Uses [atRiskClubsProvider] so only flagged clubs (Ghost + At Risk) appear —
/// healthy clubs are already visible on the Analytics dashboard overview.
class ClubHealthScreen extends ConsumerWidget {
  const ClubHealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncHealth = ref.watch(atRiskClubsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(atRiskClubsProvider);
        await ref.read(atRiskClubsProvider.future);
      },
      child: asyncHealth.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: AppColors.danger,
                ),
                const SizedBox(height: 16),
                Text(
                  'Failed to load club health data',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => ref.invalidate(atRiskClubsProvider),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (clubs) {
          if (clubs.isEmpty) {
            return LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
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
                            'All clubs are healthy',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No at-risk or ghost clubs require action.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          final ghostCount =
              clubs.where((c) => c.healthResult.status == HealthStatus.ghost).length;
          final atRiskCount =
              clubs.where((c) => c.healthResult.status == HealthStatus.atRisk).length;

          // Sort worst-first (lowest score at top)
          final sorted = [...clubs]
            ..sort(
              (a, b) => a.healthResult.score.compareTo(b.healthResult.score),
            );

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // ── Header ────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Club Health Monitor',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${clubs.length} club${clubs.length == 1 ? '' : 's'} flagged'
                        '${ghostCount > 0 ? ' · $ghostCount Ghost' : ''}'
                        '${atRiskCount > 0 ? ' · $atRiskCount At Risk' : ''}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6),
                            ),
                      ),
                      const SizedBox(height: 16),
                      _buildSummaryRow(context, ghostCount, atRiskCount),
                    ],
                  ),
                ),
              ),

              // ── Card list ─────────────────────────────
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                sliver: SliverList.builder(
                  itemCount: sorted.length,
                  itemBuilder: (context, index) =>
                      ClubHealthCard(club: sorted[index]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryRow(
    BuildContext context,
    int ghostCount,
    int atRiskCount,
  ) {
    return Row(
      children: [
        if (ghostCount > 0) ...[
          _buildStatChip(
            context,
            icon: Icons.circle_outlined,
            label: 'Ghost',
            value: '$ghostCount',
            color: AppColors.danger,
          ),
          const SizedBox(width: 10),
        ],
        if (atRiskCount > 0)
          _buildStatChip(
            context,
            icon: Icons.warning_amber_rounded,
            label: 'At Risk',
            value: '$atRiskCount',
            color: AppColors.warning,
          ),
      ],
    );
  }

  Widget _buildStatChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: color.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
