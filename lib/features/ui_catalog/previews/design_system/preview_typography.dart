import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';

class PreviewTypography extends StatelessWidget {
  const PreviewTypography({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final rows = <_TypeRow>[
      _TypeRow('headlineLarge', 'Heading Title', theme.textTheme.headlineLarge),
      _TypeRow('headlineMedium', 'Heading Title', theme.textTheme.headlineMedium),
      _TypeRow('headlineSmall', 'Section Header', theme.textTheme.headlineSmall),
      _TypeRow('titleLarge', 'Card Title', theme.textTheme.titleLarge),
      _TypeRow('titleMedium', 'List Tile Title', theme.textTheme.titleMedium),
      _TypeRow('titleSmall', 'Small Header', theme.textTheme.titleSmall),
      _TypeRow('bodyLarge', 'The quick brown fox', theme.textTheme.bodyLarge),
      _TypeRow('bodyMedium', 'The quick brown fox', theme.textTheme.bodyMedium),
      _TypeRow('bodySmall', 'Supporting copy, timestamps', theme.textTheme.bodySmall),
      _TypeRow('labelLarge', 'Button Label', theme.textTheme.labelLarge),
      _TypeRow('labelMedium', 'Chip Label', theme.textTheme.labelMedium),
      _TypeRow('labelSmall', 'Badge · Tag', theme.textTheme.labelSmall),
    ];

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: dsAppBar('Typography'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        children: [
          const DsSection(
            'Type scale',
            rules: [
              'Always use theme.textTheme.* — never hardcode fontSize',
              'Bold = w700, semi-bold = w600, medium = w500 — never FontWeight.bold',
              'Secondary text = AppColors.greyDark — never Colors.grey',
            ],
          ),
          DsLightSurface(
            child: Column(
              children: [
                for (int i = 0; i < rows.length; i++) ...[
                  _TypeScaleRow(row: rows[i]),
                  if (i < rows.length - 1)
                    Divider(color: AppColors.grey, height: 1),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeRow {
  const _TypeRow(this.token, this.sample, this.style);
  final String token;
  final String sample;
  final TextStyle? style;
}

class _TypeScaleRow extends StatelessWidget {
  const _TypeScaleRow({required this.row});

  final _TypeRow row;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              row.token,
              style: TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 10,
                color: AppColors.greyDark,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Expanded(
            child: Text(
              row.sample,
              style: row.style,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}
