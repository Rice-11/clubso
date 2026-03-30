/// Preview of the Badge Detail bottom sheet shown when tapping a badge
/// on the My Badges screen.
///
/// Shows badge emoji, name, rarity pill, description, and earn date.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

const _kBadges = [
  (
    emoji: '🏆',
    name: 'Event Champion',
    category: 'Achievement',
    rarity: 'Legendary',
    rarityColor: Color(0xFFFFD700),
    description:
        'Awarded to students who have attended 20 or more club events. '
            'Demonstrates exceptional commitment to co-curricular life.',
    earnedOn: 'Earned 12 Mar 2025',
  ),
  (
    emoji: '⭐',
    name: 'First Steps',
    category: 'Milestone',
    rarity: 'Common',
    rarityColor: Color(0xFF888888),
    description:
        'Awarded upon joining your first club. Welcome to campus life!',
    earnedOn: 'Earned 3 Sep 2024',
  ),
  (
    emoji: '🤝',
    name: 'Committee Member',
    category: 'Service',
    rarity: 'Rare',
    rarityColor: Color(0xFF5B8DD9),
    description:
        'Awarded to students serving in an official committee role within any club. '
            'Recognises leadership and contribution.',
    earnedOn: 'Earned 1 Jan 2025',
  ),
];

class PreviewBadgeDetailSheet extends StatefulWidget {
  const PreviewBadgeDetailSheet({super.key});

  @override
  State<PreviewBadgeDetailSheet> createState() =>
      _PreviewBadgeDetailSheetState();
}

class _PreviewBadgeDetailSheetState extends State<PreviewBadgeDetailSheet> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Badge Detail Sheet'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        children: [
          // Faded badge grid background
          Padding(
            padding: const EdgeInsets.all(16),
            child: Opacity(
              opacity: 0.2,
              child: GridView.count(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: List.generate(
                  6,
                  (i) => Container(
                    decoration: BoxDecoration(
                      color: AppColors.grey,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Badge selector chips
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              color: Colors.transparent,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  for (int i = 0; i < _kBadges.length; i++)
                    GestureDetector(
                      onTap: () => setState(() => _selected = i),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _selected == i
                              ? AppColors.black
                              : AppColors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.grey),
                        ),
                        child: Text(
                          _kBadges[i].name.split(' ').first,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _selected == i
                                ? AppColors.white
                                : AppColors.black,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Sheet
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 24,
                    color: Color(0x1F000000),
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.of(context).padding.bottom + 36,
              ),
              child: _BadgeDetailContent(badge: _kBadges[_selected]),
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeDetailContent extends StatelessWidget {
  const _BadgeDetailContent({required this.badge});
  final ({
    String emoji,
    String name,
    String category,
    String rarity,
    Color rarityColor,
    String description,
    String earnedOn,
  }) badge;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Handle
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.grey,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 20),

        // Emoji
        Text(badge.emoji, style: const TextStyle(fontSize: 56)),
        const SizedBox(height: 12),

        // Name
        Text(
          badge.name,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),

        // Rarity pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: badge.rarityColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            badge.rarity,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: badge.rarityColor,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Description
        Text(
          badge.description,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: AppColors.greyDark),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),

        // Earn date
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 13,
              color: AppColors.greyDark,
            ),
            const SizedBox(width: 6),
            Text(
              badge.earnedOn,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.greyDark,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
