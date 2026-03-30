/// Impact Tiles — High-Level KPI Cards with Velocity Badges.
///
/// Three key performance indicators for the analytics dashboard.
/// Each numeric tile shows a trend indicator (↑/↓ % vs last month).
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Row of KPI impact tiles.
class ImpactTiles extends StatelessWidget {
  /// Total student hours clocked.
  final double totalStudentHours;

  /// Average event success rate (0-100).
  final double avgSuccessRate;

  /// Top performing club name.
  final String topClubName;

  /// Top performing club's health score.
  final int topClubScore;

  const ImpactTiles({
    super.key,
    required this.totalStudentHours,
    required this.avgSuccessRate,
    required this.topClubName,
    required this.topClubScore,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _buildTile(
          context,
          icon: Icons.schedule_rounded,
          label: 'Student Hours Clocked',
          value: _formatHours(totalStudentHours),
          color: AppColors.info,
          trendPercent: 12.0,
          isPositiveTrend: true,
        ),
        const SizedBox(width: 14),
        _buildTile(
          context,
          icon: Icons.trending_up_rounded,
          label: 'Avg Event Success Rate',
          value: '${avgSuccessRate.round()}%',
          color: AppColors.success,
          trendPercent: 5.0,
          isPositiveTrend: true,
        ),
        const SizedBox(width: 14),
        _buildTile(
          context,
          icon: Icons.emoji_events_rounded,
          label: 'Top Performing Club',
          value: topClubName,
          subtitle: 'Score: $topClubScore',
          color: AppColors.award,
        ),
      ],
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    String? subtitle,
    required Color color,
    double? trendPercent,
    bool? isPositiveTrend,
  }) {
    final showTrend = trendPercent != null && isPositiveTrend != null;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            if (showTrend) ...[
              const SizedBox(height: 4),
              _buildTrendBadge(trendPercent, isPositiveTrend),
            ],
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.55),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendBadge(double trendPercent, bool isPositive) {
    final trendColor = isPositive ? AppColors.success : AppColors.warning;
    final icon = isPositive
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: trendColor),
        const SizedBox(width: 2),
        Text(
          '${trendPercent.toStringAsFixed(0)}% vs last month',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: trendColor,
          ),
        ),
      ],
    );
  }

  String _formatHours(double hours) {
    if (hours >= 1000) {
      return '${(hours / 1000).toStringAsFixed(1)}k hrs';
    }
    return '${hours.round()} hrs';
  }
}
