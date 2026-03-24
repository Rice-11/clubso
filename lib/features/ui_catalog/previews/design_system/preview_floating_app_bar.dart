import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';

class PreviewFloatingAppBar extends StatelessWidget {
  const PreviewFloatingAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            title: const Text(
              'Discover',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
            ),
            centerTitle: true,
            backgroundColor: AppColors.white,
            foregroundColor: AppColors.black,
            elevation: 0,
            scrolledUnderElevation: 1,
            floating: true,
            snap: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, size: 20, color: AppColors.black),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.smart_toy_outlined, size: 20),
                onPressed: () {},
              ),
            ],
          ),

          // ── Spec strip ─────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: DsSection(
                'Floating Snap',
                rules: const [
                  'floating: true · snap: true — hides on scroll-down, returns instantly on any upward scroll',
                  'Maximises browse area on discovery screens with long card lists',
                  'scrolledUnderElevation: 1 — subtle shadow when content passes beneath',
                  'Used on: Discover screen',
                ],
              ),
            ),
          ),

          // ── Demo list ──────────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) => _DemoCard(index: i),
                childCount: 20,
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 48)),
        ],
      ),
    );
  }
}

// ── Demo card ─────────────────────────────────────────────────────────────────

class _DemoCard extends StatelessWidget {
  const _DemoCard({required this.index});
  final int index;

  static const _kNames = [
    'Tech & Innovation Society',
    'Photography Club',
    'Drama & Arts Collective',
    'Debate Society',
    'Environmental Awareness Club',
    'Music Ensemble',
    'Robotics Guild',
    'Culinary Arts Club',
  ];

  static const _kCategories = [
    'Academic',
    'Arts',
    'Arts',
    'Academic',
    'Volunteer',
    'Arts',
    'Academic',
    'Arts',
  ];

  @override
  Widget build(BuildContext context) {
    final name = _kNames[index % _kNames.length];
    final category = _kCategories[index % _kCategories.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.grey),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.groups_2_outlined,
              size: 22,
              color: AppColors.brandDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  category,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 12,
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.greyDark,
          ),
        ],
      ),
    );
  }
}
