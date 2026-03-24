/// Club Health Screen.
///
/// Analytics dashboard showing health scores for all clubs.
/// Consumes [clubHealthProvider] from the data layer.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../admin/analytics/providers/club_health_providers.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../widgets/club_health_card.dart';

/// Club health monitoring screen.
///
/// Displays all clubs ranked by their health score, with visual gauges,
/// status badges, and trend indicators.
class ClubHealthScreen extends ConsumerWidget {
  const ClubHealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncHealth = ref.watch(clubHealthProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(clubHealthProvider);
          await ref.read(clubHealthProvider.future);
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
                    onPressed: () => ref.invalidate(clubHealthProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (results) {
            if (results.isEmpty) {
              return LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.analytics_outlined,
                              size: 56,
                              color: AppColors.greyDark,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No Clubs Yet',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Club health data will appear once clubs are registered.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            // Count per status tier
            final healthyCount = results
                .where((r) => r.status == HealthStatus.healthy)
                .length;
            final ghostCount = results
                .where((r) => r.status == HealthStatus.ghost)
                .length;

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // ── Header ──────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Club Health Monitor',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${results.length} club${results.length == 1 ? '' : 's'} · '
                          '$healthyCount Healthy'
                          '${ghostCount > 0 ? ' · $ghostCount Ghost' : ''}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
                        ),
                        const SizedBox(height: 16),

                        // ── Summary Row ─────────────────
                        _buildSummaryRow(context, results),
                      ],
                    ),
                  ),
                ),

                // ── Club List ───────────────────────────
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  sliver: SliverList.builder(
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      return ClubHealthCard(result: results[index]);
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Builds the summary stat chips row at the top.
  Widget _buildSummaryRow(
    BuildContext context,
    List<HealthScoreResult> results,
  ) {
    final avgScore = results.isEmpty
        ? 0.0
        : results.fold<double>(0, (sum, r) => sum + r.score) / results.length;

    return Row(
      children: [
        _buildStatChip(
          context,
          icon: Icons.speed_rounded,
          label: 'Avg Score',
          value: '${avgScore.round()}',
          color: AppColors.info,
        ),
        const SizedBox(width: 10),
        _buildStatChip(
          context,
          icon: Icons.trending_up_rounded,
          label: 'Improving',
          value: '${results.where((r) => r.trend == HealthTrend.up).length}',
          color: AppColors.success,
        ),
        const SizedBox(width: 10),
        _buildStatChip(
          context,
          icon: Icons.trending_down_rounded,
          label: 'Declining',
          value: '${results.where((r) => r.trend == HealthTrend.down).length}',
          color: AppColors.danger,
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
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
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
      ),
    );
  }
}
