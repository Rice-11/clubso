/// Club Card widget for CLUBSO.
///
/// Displays a club summary in a card format for the directory list.
/// Tapping navigates to the Club Profile page.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:clubso/core/models/club_model.dart';

/// Card widget showing club name, category badge, and description preview.
///
/// Usage:
/// ```dart
/// ClubCard(club: clubModel);
/// ```
class ClubCard extends StatelessWidget {
  const ClubCard({super.key, required this.club});

  final ClubModel club;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        onTap: () => context.push('/club/${club.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Club avatar / logo placeholder
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _categoryColor(club.category).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: club.logoUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          club.logoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _buildCategoryIcon(club.category, theme),
                        ),
                      )
                    : _buildCategoryIcon(club.category, theme),
              ),

              const SizedBox(width: 14),

              // Club info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      club.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    if (club.description != null)
                      Text(
                        club.description!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 8),
                    _CategoryBadge(category: club.category),
                  ],
                ),
              ),

              // Chevron
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryIcon(String category, ThemeData theme) {
    return Center(
      child: Icon(
        _categoryIcon(category),
        color: _categoryColor(category),
        size: 28,
      ),
    );
  }

  static IconData _categoryIcon(String category) {
    switch (category) {
      case 'Academic':
        return Icons.school_rounded;
      case 'Sports':
        return Icons.sports_soccer_rounded;
      case 'Arts':
        return Icons.palette_rounded;
      case 'Cultural':
        return Icons.diversity_3_rounded;
      default:
        return Icons.groups_rounded;
    }
  }

  static Color _categoryColor(String category) {
    switch (category) {
      case 'Academic':
        return const Color(0xFF3B82F6);
      case 'Sports':
        return const Color(0xFF10B981);
      case 'Arts':
        return const Color(0xFFF59E0B);
      case 'Cultural':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF8B5CF6);
    }
  }
}

/// Small badge chip showing the club category.
class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    final color = ClubCard._categoryColor(category);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        category,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
