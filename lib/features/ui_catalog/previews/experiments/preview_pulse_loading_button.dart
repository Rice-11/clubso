/// Showcase for the [PulseLoadingButton] widget.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'pulse_loading_button.dart';

class PreviewPulseLoadingButton extends StatelessWidget {
  const PreviewPulseLoadingButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Pulse Loading Button'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.grey, height: 1),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Interactive loading button with pulse animation. Tap to trigger — returns true for success (hollow ring stays), false to reset.',
            style: TextStyle(fontSize: 14, color: AppColors.greyDark, height: 1.5),
          ),
          const SizedBox(height: 32),

          // Default brand variant
          Text('Default (brand)',
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                  color: AppColors.greyDark)),
          const SizedBox(height: 12),
          PulseLoadingButton(
            text: 'Submit Application',
            onPressed: () async {
              await Future.delayed(const Duration(seconds: 2));
              return true;
            },
          ),
          const SizedBox(height: 24),

          // Danger variant
          Text('Danger variant',
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                  color: AppColors.greyDark)),
          const SizedBox(height: 12),
          PulseLoadingButton(
            text: 'Delete Account',
            backgroundColor: AppColors.danger,
            foregroundColor: AppColors.white,
            onPressed: () async {
              await Future.delayed(const Duration(seconds: 2));
              return false; // resets button
            },
          ),
          const SizedBox(height: 32),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.brand.withValues(alpha: 0.06),
              border: Border.all(color: AppColors.brand.withValues(alpha: 0.2)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Notes',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brand)),
                const SizedBox(height: 8),
                for (final note in [
                  'Tap to trigger the pulse animation from your tap position',
                  'Returns true → hollow ring stays (success state)',
                  'Returns false → animation reverses back to filled button',
                  'onPressed receives a Future<bool>',
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• ', style: TextStyle(color: AppColors.greyDark)),
                        Expanded(
                          child: Text(note,
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.greyDark,
                                  height: 1.4)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
