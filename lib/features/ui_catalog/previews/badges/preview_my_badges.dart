import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// Mock badge data
const _kBadges = [
  {
    'name': 'Event Enthusiast',
    'category': 'Participation',
    'emoji': '🎯',
    'rarity': 'rare',
    'description': 'Attended 5 or more club events.',
    'date': '15 Mar 25',
    'fullDate': '15 March 2025',
  },
  {
    'name': 'Club Joiner',
    'category': 'Membership',
    'emoji': '🤝',
    'rarity': 'common',
    'description': 'Joined your first club.',
    'date': '2 Feb 25',
    'fullDate': '2 February 2025',
  },
  {
    'name': 'Hackathon Hero',
    'category': 'Achievement',
    'emoji': '💻',
    'rarity': 'epic',
    'description': 'Participated in the Annual Hackathon.',
    'date': '22 Mar 25',
    'fullDate': '22 March 2025',
  },
  {
    'name': 'Volunteer Star',
    'category': 'Service',
    'emoji': '⭐',
    'rarity': 'rare',
    'description': 'Completed a volunteer event.',
    'date': '10 Jan 25',
    'fullDate': '10 January 2025',
  },
  {
    'name': 'Committee Member',
    'category': 'Leadership',
    'emoji': '🏛️',
    'rarity': 'epic',
    'description': 'Appointed as a committee member in a club.',
    'date': '5 Dec 24',
    'fullDate': '5 December 2024',
  },
  {
    'name': 'Social Butterfly',
    'category': 'Participation',
    'emoji': '🦋',
    'rarity': 'legendary',
    'description': 'Member of 3 or more clubs simultaneously.',
    'date': '1 Mar 25',
    'fullDate': '1 March 2025',
  },
];

// Grouped by category
final _kGrouped = () {
  final grouped = <String, List<Map<String, dynamic>>>{};
  for (final b in _kBadges) {
    final key = b['category'] as String;
    grouped.putIfAbsent(key, () => []).add(b);
  }
  return grouped;
}();

class PreviewMyBadges extends StatelessWidget {
  const PreviewMyBadges({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('My Badges'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _SummaryCard(total: _kBadges.length, theme: theme),
          const SizedBox(height: 20),
          ..._kGrouped.entries.expand(
            (entry) => [
              _CategoryHeader(
                label: entry.key,
                emoji: entry.value.first['emoji'] as String,
                count: entry.value.length,
                theme: theme,
              ),
              const SizedBox(height: 10),
              _BadgeGrid(badges: entry.value),
              const SizedBox(height: 24),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Summary card ────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.total, required this.theme});

  final int total;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.brand.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Text('🏆', style: TextStyle(fontSize: 36)),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$total badge${total != 1 ? 's' : ''} earned',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Keep attending events to earn more!',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Category header ─────────────────────────────────────────────────────────

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({
    required this.label,
    required this.emoji,
    required this.count,
    required this.theme,
  });

  final String label;
  final String emoji;
  final int count;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
            color: AppColors.greyDark,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.grey.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: theme.textTheme.labelSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

// ── Badge grid ───────────────────────────────────────────────────────────────

class _BadgeGrid extends StatelessWidget {
  const _BadgeGrid({required this.badges});

  final List<Map<String, dynamic>> badges;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.62,
      ),
      itemCount: badges.length,
      itemBuilder: (context, i) => _BadgeTile(badge: badges[i]),
    );
  }
}

// ── Individual badge tile ────────────────────────────────────────────────────

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge});

  final Map<String, dynamic> badge;

  Color _rarityColor(String? rarity) => switch (rarity) {
        'legendary' => const Color(0xFFB8860B),
        'epic' => const Color(0xFF7B2FBE),
        'rare' => const Color(0xFF1565C0),
        _ => AppColors.greyDark,
      };

  Color _rarityBg(String? rarity) => switch (rarity) {
        'legendary' => const Color(0xFFFFF8E1),
        'epic' => const Color(0xFFF3E5F5),
        'rare' => const Color(0xFFE3F2FD),
        _ => AppColors.white,
      };

  String _rarityLabel(String? rarity) => switch (rarity) {
        'legendary' => 'LEGENDARY',
        'epic' => 'EPIC',
        'rare' => 'RARE',
        _ => 'COMMON',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rarity = badge['rarity'] as String?;

    return GestureDetector(
      onTap: () => _showDetail(context),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _rarityBg(rarity),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _rarityColor(rarity).withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              badge['emoji'] as String,
              style: const TextStyle(fontSize: 30),
            ),
            const SizedBox(height: 6),
            Text(
              badge['name'] as String,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color:
                    _rarityColor(rarity).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _rarityLabel(rarity),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: _rarityColor(rarity),
                  letterSpacing: 0.4,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              badge['date'] as String,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.greyDark,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context) {
    final theme = Theme.of(context);
    final rarity = badge['rarity'] as String?;

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              badge['emoji'] as String,
              style: const TextStyle(fontSize: 56),
            ),
            const SizedBox(height: 12),
            Text(
              badge['name'] as String,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: _rarityColor(rarity).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _rarityLabel(rarity),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _rarityColor(rarity),
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              badge['description'] as String,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.greyDark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'Earned on ${badge['fullDate']}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
