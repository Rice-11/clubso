library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../models/badge_model.dart';
import '../providers/badge_providers.dart';

class MyBadgesScreen extends ConsumerWidget {
  const MyBadgesScreen({required this.profileId, super.key});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badgesAsync = ref.watch(earnedBadgesProvider(profileId));
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('My Badges'), centerTitle: true),
      body: badgesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: AppColors.danger,
                ),
                const SizedBox(height: 12),
                Text(
                  'Failed to load badges',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  e.toString(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        data: (badges) => badges.isEmpty
            ? _EmptyState(theme: theme)
            : _BadgeList(badges: badges, theme: theme),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
// Empty state
// ─────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.theme});
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('🏅', style: const TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          Text(
            'No badges yet',
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Attend events and join clubs to earn badges',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.greyDark,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
// Badge list with summary + grouped sections
// ─────────────────────────────────────────────────────────────────────

class _BadgeList extends StatelessWidget {
  const _BadgeList({required this.badges, required this.theme});

  final List<EarnedBadgeModel> badges;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    // Group by raw category string so DB categories are preserved exactly.
    final grouped = <String, List<EarnedBadgeModel>>{};
    for (final b in badges) {
      final key = b.badgeCategory?.displayLabel ?? 'Other';
      grouped.putIfAbsent(key, () => []).add(b);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _SummaryCard(total: badges.length, theme: theme),
        const SizedBox(height: 20),
        ...grouped.entries.expand(
          (entry) => [
            _CategoryHeader(
              label: entry.key,
              emoji: entry.value.first.badgeCategory?.emoji ?? '🏅',
              count: entry.value.length,
              theme: theme,
            ),
            const SizedBox(height: 10),
            _BadgeGrid(badges: entry.value),
            const SizedBox(height: 24),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
// Summary card
// ─────────────────────────────────────────────────────────────────────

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
        border: Border.all(color: AppColors.brand.withValues(alpha: 0.3)),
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

// ─────────────────────────────────────────────────────────────────────
// Category section header
// ─────────────────────────────────────────────────────────────────────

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
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
// Badge grid
// ─────────────────────────────────────────────────────────────────────

class _BadgeGrid extends StatelessWidget {
  const _BadgeGrid({required this.badges});
  final List<EarnedBadgeModel> badges;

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
      itemBuilder: (context, i) => _BadgeTile(earned: badges[i]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
// Individual badge tile
// ─────────────────────────────────────────────────────────────────────

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.earned});
  final EarnedBadgeModel earned;

  Color _rarityColor(BadgeRarity? rarity) => switch (rarity) {
    BadgeRarity.legendary => const Color(0xFFB8860B),
    BadgeRarity.epic => const Color(0xFF7B2FBE),
    BadgeRarity.rare => const Color(0xFF1565C0),
    _ => AppColors.greyDark,
  };

  Color _rarityBg(BadgeRarity? rarity, {Color fallback = AppColors.white}) =>
      switch (rarity) {
        BadgeRarity.legendary => const Color(0xFFFFF8E1),
        BadgeRarity.epic => const Color(0xFFF3E5F5),
        BadgeRarity.rare => const Color(0xFFE3F2FD),
        _ => fallback,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rarity = earned.badgeRarity;
    final dateStr = DateFormat('d MMM yy').format(earned.awardedAt.toLocal());

    return GestureDetector(
      onTap: () => _showDetail(context),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _rarityBg(rarity, fallback: theme.colorScheme.surface),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _rarityColor(rarity).withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon / emoji
            earned.badgeIconUrl != null
                ? Image.network(
                    earned.badgeIconUrl!,
                    height: 36,
                    width: 36,
                    errorBuilder: (_, _, _) => _categoryEmoji(),
                  )
                : _categoryEmoji(),
            const SizedBox(height: 6),
            // Name
            Text(
              earned.badgeName ?? 'Badge',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            // Rarity chip
            if (rarity != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _rarityColor(rarity).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  rarity.label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: _rarityColor(rarity),
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            const SizedBox(height: 3),
            // Date
            Text(
              dateStr,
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

  Widget _categoryEmoji() {
    final emoji = earned.badgeCategory?.emoji ?? '🏅';
    return Text(emoji, style: const TextStyle(fontSize: 30));
  }

  void _showDetail(BuildContext context) {
    final theme = Theme.of(context);
    final rarity = earned.badgeRarity;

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
              earned.badgeCategory?.emoji ?? '🏅',
              style: const TextStyle(fontSize: 56),
            ),
            const SizedBox(height: 12),
            Text(
              earned.badgeName ?? 'Badge',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            if (rarity != null) ...[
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
                  rarity.label,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _rarityColor(rarity),
                    fontSize: 13,
                  ),
                ),
              ),
            ],
            if (earned.badgeDescription != null &&
                earned.badgeDescription!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                earned.badgeDescription!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.greyDark,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Earned on ${DateFormat('d MMMM yyyy').format(earned.awardedAt.toLocal())}',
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
