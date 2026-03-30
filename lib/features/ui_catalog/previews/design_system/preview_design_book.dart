import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';

class PreviewDesignBook extends StatelessWidget {
  const PreviewDesignBook({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: dsAppBar('Design Book'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        children: [
          // ── Colour ──────────────────────────────────────────────────────────
          const DsSection('Colour'),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _Swatch(color: AppColors.brand, label: 'brand'),
              _Swatch(color: AppColors.brandDark, label: 'brandDark'),
              _Swatch(color: AppColors.brandLight, label: 'brandLight'),
              _Swatch(
                color: AppColors.white,
                label: 'white',
                border: Border.all(color: AppColors.grey),
              ),
              _Swatch(color: AppColors.black, label: 'black'),
              _Swatch(color: AppColors.grey, label: 'grey'),
              _Swatch(color: AppColors.greyDark, label: 'greyDark'),
              _Swatch(color: AppColors.danger, label: 'danger'),
              _Swatch(color: AppColors.info, label: 'info'),
              _Swatch(color: AppColors.success, label: 'success'),
              _Swatch(color: AppColors.warning, label: 'warning'),
              _Swatch(color: AppColors.award, label: 'award'),
            ],
          ),
          const SizedBox(height: 32),

          // ── Typography ───────────────────────────────────────────────────────
          const DsSection('Typography'),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Heading Title',
                  style: Theme.of(context).textTheme.headlineLarge),
              const SizedBox(height: 8),
              Text('Heading Title',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text('Heading Title',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text('Heading Title',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('The quick brown fox',
                  style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 8),
              Text('The quick brown fox',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 8),
              Text('The quick brown fox',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Text('Button Label',
                  style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
          const SizedBox(height: 32),

          // ── Buttons ──────────────────────────────────────────────────────────
          const DsSection('Buttons'),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton(
                onPressed: () {},
                child: const Text('Primary'),
              ),
              OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.brand,
                  side: BorderSide(color: AppColors.brand),
                ),
                child: const Text('Secondary'),
              ),
              TextButton(
                onPressed: () {},
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.brand,
                ),
                child: const Text('Ghost'),
              ),
              FilledButton(
                onPressed: () {},
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: AppColors.white,
                ),
                child: const Text('Destructive'),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // ── Text field ───────────────────────────────────────────────────────
          const DsSection('Text field'),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'University Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 32),

          // ── Card ─────────────────────────────────────────────────────────────
          const DsSection('Card'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Card Title',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('Supporting subtitle text goes here.',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.greyDark)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          // ── Chips ─────────────────────────────────────────────────────────────
          const DsSection('Chips'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                label: const Text('Sports'),
                selected: false,
                onSelected: (_) {},
              ),
              FilterChip(
                label: const Text('Arts'),
                selected: true,
                onSelected: (_) {},
              ),
              ActionChip(
                label: const Text('View all'),
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: 32),

          // ── Avatar ────────────────────────────────────────────────────────────
          const DsSection('Avatar'),
          Row(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.brandLight,
                child: Text(
                  'AB',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.brandDark,
                      ),
                ),
              ),
              const SizedBox(width: 16),
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.brandLight,
                child: Text(
                  'CD',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.brandDark,
                      ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.label,
    this.border,
  });

  final Color color;
  final String label;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
            border: border,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Pretendard',
            fontSize: 10,
            color: AppColors.greyDark,
          ),
        ),
      ],
    );
  }
}
