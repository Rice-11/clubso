import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';

// Neutral gray highlights spacing blocks without distracting from the layout.
const _kGapColor = Color(0xFFEBEDF0);

class PreviewSpacing extends StatelessWidget {
  const PreviewSpacing({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: dsAppBar('Spacing'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 48),
        children: [
          const DsSection(
            'Spacing Scale',
            rules: [
              '4pt base grid — all values are multiples of 4',
              'Page horizontal padding = 16 always',
              'Card inner padding = 16 always',
            ],
          ),
          const SizedBox(height: 16),

          const _SpacingToken(
            value: 4,
            usage: 'Inline gap · icon next to text',
            demo: _Demo4(),
          ),

          const _SpacingToken(
            value: 8,
            usage: 'Small gap · related text lines',
            demo: _Demo8(),
          ),

          const _SpacingToken(
            value: 12,
            usage: 'Stacked cards · list row gap',
            demo: _Demo12(),
          ),

          const _SpacingToken(
            value: 16,
            usage: 'Page padding · Card padding · Form gap',
            demo: _Demo16(),
          ),

          const _SpacingToken(
            value: 20,
            usage: 'Section header top margin',
            demo: _Demo20(),
          ),

          const _SpacingToken(
            value: 24,
            usage: 'Sub-section spacing · group gap',
            demo: _Demo24(),
          ),

          const _SpacingToken(
            value: 32,
            usage: 'Scroll bottom padding',
            demo: _Demo32(),
          ),

          const _SpacingToken(
            value: 52,
            usage: 'Bottom CTA bar height',
            demo: _Demo52(),
          ),
        ],
      ),
    );
  }
}

class _SpacingToken extends StatelessWidget {
  const _SpacingToken({
    required this.value,
    required this.usage,
    required this.demo,
  });

  final int value;
  final String usage;
  final Widget demo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.grey),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${value}px',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.black,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    usage,
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 11,
                      color: AppColors.greyDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            demo,
          ],
        ),
      ),
    );
  }
}

class _HGap extends StatelessWidget {
  const _HGap(this.width);
  final double width;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: 20,
        color: _kGapColor,
      );
}

class _VGap extends StatelessWidget {
  const _VGap(this.height);
  final double height;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        color: _kGapColor,
      );
}

class _MiniRow extends StatelessWidget {
  const _MiniRow({this.label = 'List item'});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.grey),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              color: AppColors.grey,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(width: 80, height: 9, decoration: BoxDecoration(color: AppColors.black, borderRadius: BorderRadius.circular(3))),
              const SizedBox(height: 4),
              Container(width: 52, height: 7, decoration: BoxDecoration(color: AppColors.grey, borderRadius: BorderRadius.circular(3))),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.width});
  final double width;
  static const double height = 9;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.black,
          borderRadius: BorderRadius.circular(3),
        ),
      );
}

class _SkeletonLineLight extends StatelessWidget {
  const _SkeletonLineLight({required this.width});
  final double width;
  static const double height = 8;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.grey,
          borderRadius: BorderRadius.circular(3),
        ),
      );
}

class _Demo4 extends StatelessWidget {
  const _Demo4();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_border_rounded, size: 16, color: AppColors.black),
        const _HGap(4),
        Text(
          'Star rating',
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 13,
            color: AppColors.black,
          ),
        ),
        const SizedBox(width: 24),
        const Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.black),
        const _HGap(4),
        Text(
          'Private',
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 13,
            color: AppColors.black,
          ),
        ),
      ],
    );
  }
}

class _Demo8 extends StatelessWidget {
  const _Demo8();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Club Name',
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.black,
          ),
        ),
        const _VGap(8),
        Text(
          'Sports · 142 members',
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 12,
            color: AppColors.greyDark,
          ),
        ),
      ],
    );
  }
}

class _Demo12 extends StatelessWidget {
  const _Demo12();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        _MiniRow(label: 'First item'),
        _VGap(12),
        _MiniRow(label: 'Second item'),
      ],
    );
  }
}

class _Demo16 extends StatelessWidget {
  const _Demo16();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const _HGap(16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SkeletonLine(width: 100),
                      const SizedBox(height: 6),
                      const _SkeletonLineLight(width: 64),
                    ],
                  ),
                ),
              ),
              const _HGap(16),
            ],
          ),
        ),
        const _VGap(16),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const _HGap(16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SkeletonLine(width: 80),
                      const SizedBox(height: 6),
                      const _SkeletonLineLight(width: 52),
                    ],
                  ),
                ),
              ),
              const _HGap(16),
            ],
          ),
        ),
      ],
    );
  }
}

class _Demo20 extends StatelessWidget {
  const _Demo20();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _MiniRow(),
        const _VGap(20),
        Text(
          'NEXT SECTION',
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
            color: AppColors.greyDark,
          ),
        ),
        const SizedBox(height: 10),
        const _MiniRow(),
      ],
    );
  }
}

class _Demo24 extends StatelessWidget {
  const _Demo24();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'About',
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.black,
          ),
        ),
        const SizedBox(height: 8),
        const _SkeletonLineLight(width: double.infinity),
        const SizedBox(height: 5),
        const _SkeletonLineLight(width: 160),
        const _VGap(24),
        Text(
          'Members',
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.black,
          ),
        ),
        const SizedBox(height: 8),
        const _SkeletonLineLight(width: double.infinity),
        const SizedBox(height: 5),
        const _SkeletonLineLight(width: 120),
      ],
    );
  }
}

class _Demo32 extends StatelessWidget {
  const _Demo32();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _MiniRow(label: 'Last list item'),
        const _VGap(32),
        Row(
          children: [
            const Icon(Icons.keyboard_arrow_down_rounded,
                size: 14, color: AppColors.greyDark),
            const SizedBox(width: 4),
            Text(
              'end of scroll',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 11,
                color: AppColors.greyDark,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Demo52 extends StatelessWidget {
  const _Demo52();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: _kGapColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.grey),
      ),
      child: Center(
        child: Text(
          'Bottom CTA bar  ·  52px',
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.greyDark,
          ),
        ),
      ),
    );
  }
}
