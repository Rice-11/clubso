/// Impact Tiles — High-Level KPI Cards.
///
/// Three key performance indicators for the analytics dashboard.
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
        ),
        const SizedBox(width: 14),
        _buildTile(
          context,
          icon: Icons.trending_up_rounded,
          label: 'Avg Event Success Rate',
          value: '${avgSuccessRate.round()}%',
          color: AppColors.success,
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
  }) {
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

  String _formatHours(double hours) {
    if (hours >= 1000) {
      return '${(hours / 1000).toStringAsFixed(1)}k hrs';
    }
    return '${hours.round()} hrs';
  }
}
