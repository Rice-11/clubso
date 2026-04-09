/// Club Detail Modal — Banner / hero header.
///
/// Light / Vercel-style: white background with a thin brand accent bar at top.
library;

import 'package:flutter/material.dart';

import '../../../../core/models/club_model.dart';
import '../../../../core/theme/app_colors.dart';
import 'club_detail_tokens.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Banner header
// ─────────────────────────────────────────────────────────────────────────────

class ClubDetailBanner extends StatelessWidget {
  const ClubDetailBanner({super.key, required this.club});

  final ClubModel club;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.grey)),
      ),
      child: Stack(
        children: [
          // Subtle dot grid
          Positioned.fill(
            child: CustomPaint(painter: _GridPainter()),
          ),

          // 3 px brand accent line at very top
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(height: 3, color: AppColors.brand),
          ),

          // Content: logo + name + badges
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Logo
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.white,
                      border: Border.all(color: AppColors.grey, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.black.withValues(alpha: 0.07),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      image: club.logoUrl != null
                          ? DecorationImage(
                              image: NetworkImage(club.logoUrl!),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: club.logoUrl == null
                        ? Center(
                            child: Text(
                              club.name.isNotEmpty
                                  ? club.name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                color: AppColors.brand,
                              ),
                            ),
                          )
                        : null,
                  ),

                  const SizedBox(height: 10),

                  // Club name
                  Text(
                    club.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.black,
                      letterSpacing: 0.1,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 8),

                  // Status + category badges
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StatusBadge(status: club.status),
                      const SizedBox(width: 8),
                      _CategoryBadge(category: club.category),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Close button
          Positioned(
            top: 12,
            right: 12,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(
                Icons.close_rounded,
                color: AppColors.black,
                size: 18,
              ),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.grey.withValues(alpha: 0.7),
                padding: const EdgeInsets.all(6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Subtle dot-grid background painter for the banner.
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.black.withValues(alpha: 0.03)
      ..strokeWidth = 1;
    const step = 20.0;
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Badge widgets
// ─────────────────────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status.toLowerCase()) {
      'active' => AppColors.success,
      'pending' => AppColors.warning,
      'suspended' || 'inactive' => AppColors.warning,
      'dissolved' || 'ghost' => AppColors.danger,
      _ => kDetailSubtext,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      child: Text(
        category,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: AppColors.info,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
