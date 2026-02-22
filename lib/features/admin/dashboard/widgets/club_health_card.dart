/// Club Health Card widget for the Analytics dashboard.
///
/// Displays a single club's health score with a circular gauge,
/// status badge, trend icon, and per-pillar breakdown.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../edge/health_score/health_score_result.dart';

/// Card displaying a club's health score and breakdown.
class ClubHealthCard extends StatelessWidget {
  final HealthScoreResult result;

  const ClubHealthCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final statusColor = _colorForStatus(result.status);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.15),
        ),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            // ── Score Gauge ────────────────────────────
            SizedBox(
              width: 64,
              height: 64,
              child: CustomPaint(
                painter: _ScoreGaugePainter(
                  score: result.score,
                  color: statusColor,
                ),
                child: Center(
                  child: Text(
                    '${result.displayScore}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 16),

            // ── Club Info ─────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + Trend
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          result.clubName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _buildTrendIcon(result.trend),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      result.status.label,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Pillar Breakdown
                  Row(
                    children: [
                      _buildPillar(
                        'Recency',
                        result.recencyScore,
                        Icons.schedule_rounded,
                      ),
                      const SizedBox(width: 12),
                      _buildPillar(
                        'Engagement',
                        result.engagementScore,
                        Icons.people_outline_rounded,
                      ),
                      const SizedBox(width: 12),
                      _buildPillar(
                        'Consistency',
                        result.consistencyScore,
                        Icons.timeline_rounded,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendIcon(HealthTrend trend) {
    switch (trend) {
      case HealthTrend.up:
        return Icon(
          Icons.trending_up_rounded,
          color: AppColors.success,
          size: 22,
        );
      case HealthTrend.down:
        return Icon(
          Icons.trending_down_rounded,
          color: AppColors.danger,
          size: 22,
        );
      case HealthTrend.stable:
        return Icon(
          Icons.trending_flat_rounded,
          color: AppColors.greyDark,
          size: 22,
        );
    }
  }

  Widget _buildPillar(String label, double score, IconData icon) {
    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.greyDark),
          const SizedBox(width: 3),
          Text(
            '${score.round()}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.greyDark,
            ),
          ),
        ],
      ),
    );
  }

  Color _colorForStatus(HealthStatus status) {
    switch (status) {
      case HealthStatus.elite:
        return AppColors.brand;
      case HealthStatus.active:
        return AppColors.success;
      case HealthStatus.stagnant:
        return AppColors.warning;
      case HealthStatus.atRisk:
        return AppColors.danger;
    }
  }
}

/// Custom painter for a circular score gauge arc.
class _ScoreGaugePainter extends CustomPainter {
  final double score;
  final Color color;

  _ScoreGaugePainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 4;

    // Background track
    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    // Score arc
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final sweepAngle = (score / 100) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start from top
      sweepAngle,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreGaugePainter old) =>
      old.score != score || old.color != color;
}
