import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';

class PreviewCards extends StatelessWidget {
  const PreviewCards({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: dsAppBar('Cards'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Section 1: Standard Card ──────────────────────────────────────
          DsSection(
            'Standard',
            rules: [
              'Zero elevation — border only (AppColors.grey, 1px)',
              'Border radius: 16',
              'Inner padding: 16',
              'No dividers inside — use spacing',
            ],
          ),
          DsLightSurface(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.brandLight,
                          child: Icon(
                            Icons.group_outlined,
                            size: 18,
                            color: AppColors.brandDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Photography Club',
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                '48 members · Active',
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: AppColors.greyDark),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: AppColors.greyDark,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'A community of photography enthusiasts. We meet every Wednesday for shoots and editing sessions.',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.greyDark),
                    ),
                  ],
                ),
              ),
            ),
          ),
          DsDarkSurface(
            child: Card(
              color: const Color(0xFF3D4448),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.brandLight,
                          child: Icon(
                            Icons.group_outlined,
                            size: 18,
                            color: AppColors.brandDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Photography Club',
                                style: theme.textTheme.titleSmall
                                    ?.copyWith(color: AppColors.white),
                              ),
                              Text(
                                '48 members · Active',
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: AppColors.grey),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: AppColors.grey,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'A community of photography enthusiasts. We meet every Wednesday for shoots and editing sessions.',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Section 2: Tinted Card ────────────────────────────────────────
          DsSection(
            'Tinted',
            rules: [
              'brandLight at 50% alpha — for profile headers, feature banners',
              'Border radius: 20',
              'No border — color provides definition',
            ],
          ),
          DsLightSurface(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.brandLight.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ahmad Razif',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Computer Science · Year 3',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: AppColors.greyDark),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const _StatChip('3 Clubs'),
                      const SizedBox(width: 8),
                      const _StatChip('12 Events'),
                      const SizedBox(width: 8),
                      const _StatChip('8 Badges'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Section 3: Nested radius rule ─────────────────────────────────
          DsSection(
            'Nested radius',
            rules: [
              'Child border radius must always be ≤ parent border radius',
              'Card (r16) → inner container (r12) → button/chip (pill or r8) — always decreasing',
            ],
          ),
          DsLightSurface(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.grey.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Text(
                        'Inner container r12',
                        style: theme.textTheme.bodySmall,
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: () {},
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brand,
                          foregroundColor: AppColors.black,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          textStyle: theme.textTheme.labelSmall,
                        ),
                        child: const Text('r∞ pill'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.black,
        ),
      ),
    );
  }
}
