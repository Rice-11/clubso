import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';

class PreviewColours extends StatelessWidget {
  const PreviewColours({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: dsAppBar('Colour'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        children: [
          // ── Brand ─────────────────────────────────────────────────────────────
          const DsSection(
            'Brand',
            rules: [
              'Use sparingly — active nav, primary CTAs, tinted backgrounds only',
              'Never flood the UI with brand green',
              'brandLight at 50% alpha for tinted backgrounds',
            ],
          ),
          _swatchGroup([
            _SwatchData(
              color: AppColors.brand,
              label: 'brand',
              hex: '#3C7853',
              lightText: false,
            ),
            _SwatchData(
              color: AppColors.brandDark,
              label: 'brandDark',
              hex: '#2B5E3F',
              lightText: true,
            ),
            _SwatchData(
              color: AppColors.brandLight,
              label: 'brandLight',
              hex: '#B5DECA',
              lightText: false,
            ),
          ]),
          const SizedBox(height: 24),

          // ── Semantic ──────────────────────────────────────────────────────────
          const DsSection(
            'Semantic',
            rules: [
              'danger = destructive/error only',
              'info ≠ success — separate contexts',
              'Never place info (blue) directly adjacent to brand (green)',
              'award = badges and celebrations only',
            ],
          ),
          _swatchGroup([
            _SwatchData(
              color: AppColors.danger,
              label: 'danger',
              hex: '#E74C3C',
              lightText: true,
            ),
            _SwatchData(
              color: AppColors.info,
              label: 'info',
              hex: '#658BD6',
              lightText: true,
            ),
            _SwatchData(
              color: AppColors.success,
              label: 'success',
              hex: '#27AE60',
              lightText: true,
            ),
            _SwatchData(
              color: AppColors.warning,
              label: 'warning',
              hex: '#F39C12',
              lightText: false,
            ),
            _SwatchData(
              color: AppColors.award,
              label: 'award',
              hex: '#F4B942',
              lightText: false,
            ),
          ]),
          const SizedBox(height: 24),

          // ── Neutral ───────────────────────────────────────────────────────────
          const DsSection(
            'Neutral',
            rules: [
              'Never use #FFFFFF — use white (#F8F9FA)',
              'Never use #000000 — use black (#2D3436)',
              'grey = borders, dividers, disabled',
              'greyDark = secondary text, icons at rest',
            ],
          ),
          _swatchGroup([
            _SwatchData(
              color: AppColors.white,
              label: 'white',
              hex: '#F8F9FA',
              lightText: false,
              border: Border.all(color: AppColors.grey),
            ),
            _SwatchData(
              color: AppColors.black,
              label: 'black',
              hex: '#2D3436',
              lightText: true,
            ),
            _SwatchData(
              color: AppColors.grey,
              label: 'grey',
              hex: '#E8EAED',
              lightText: false,
            ),
            _SwatchData(
              color: AppColors.greyDark,
              label: 'greyDark',
              hex: '#636E72',
              lightText: true,
            ),
          ]),
        ],
      ),
    );
  }

  Widget _swatchGroup(List<_SwatchData> swatches) {
    return Column(
      children: swatches
          .map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _FullWidthSwatch(data: s),
              ))
          .toList(),
    );
  }
}

class _SwatchData {
  const _SwatchData({
    required this.color,
    required this.label,
    required this.hex,
    required this.lightText,
    this.border,
  });

  final Color color;
  final String label;
  final String hex;
  final bool lightText;
  final BoxBorder? border;
}

class _FullWidthSwatch extends StatelessWidget {
  const _FullWidthSwatch({required this.data});

  final _SwatchData data;

  @override
  Widget build(BuildContext context) {
    final textColor = data.lightText ? AppColors.white : AppColors.black;

    return Container(
      height: 64,
      width: double.infinity,
      decoration: BoxDecoration(
        color: data.color,
        borderRadius: BorderRadius.circular(8),
        border: data.border,
      ),
      child: Align(
        alignment: Alignment.bottomLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 12, bottom: 10),
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontFamily: 'Pretendard',
                color: textColor,
              ),
              children: [
                TextSpan(
                  text: '${data.label}  ',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(
                  text: data.hex,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
