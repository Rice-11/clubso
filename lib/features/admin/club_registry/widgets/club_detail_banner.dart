/// Club Detail Modal — Banner / hero header.
///
/// Extracted from `club_detail_modal.dart` to reduce file size.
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
      height: 180,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1A3A2F),
            Color(0xFF0D2419),
            Color(0xFF1E3D2A),
          ],
        ),
      ),
      child: Stack(
        children: [
          // Subtle grid overlay for visual depth
          Positioned.fill(
            child: CustomPaint(painter: _GridPainter()),
          ),

          // Content: logo + name + badges
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: kDetailCard,
                    border: Border.all(
                      color: kDetailBrand.withValues(alpha: 0.6),
                      width: 2.5,
                    ),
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
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: kDetailText,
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
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: kDetailText,
                    letterSpacing: 0.2,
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

          // Close button
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, color: kDetailText, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.3),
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
      ..color = AppColors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1;
    const step = 24.0;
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
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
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
        color: AppColors.info.withValues(alpha: 0.15),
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
