import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';
import 'package:clubso/core/widgets/pulse_loading_button.dart';

class PreviewPulseLoadingButton extends StatelessWidget {
  const PreviewPulseLoadingButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: dsAppBar('Pulse Loading Button'),
      backgroundColor: AppColors.white,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          DsSection(
            'Pulse Loading Button',
            rules: [
              'idle → loading: spinner in place of text, fill stays intact',
              'loading → success: fill erases radially, success text revealed below',
              'loading → failure: horizontal shake + error text, auto-resets after 2.5 s',
              'Uses CustomPainter + BlendMode.dstOut — GPU-accelerated erase',
              'Use for irreversible single-submission actions only',
            ],
          ),
          _PulseDemo(),
        ],
      ),
    );
  }
}

class _PulseDemo extends StatelessWidget {
  const _PulseDemo();

  @override
  Widget build(BuildContext context) {
    return DsLightSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Success path
          _DemoRow(
            label: 'Success — request accepted',
            child: PulseLoadingButton(
              text: 'Apply to Join',

              successText: 'Request sent',
              failureText: 'Failed — try again',
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.white,
              onPressed: () async {
                await Future.delayed(const Duration(milliseconds: 1400));
                return true;
              },
            ),
          ),
          const SizedBox(height: 20),

          // Failure path
          _DemoRow(
            label: 'Failure — shakes and auto-resets',
            child: PulseLoadingButton(
              text: 'Apply to Join',

              successText: 'Request sent',
              failureText: 'Failed — try again',
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.white,
              onPressed: () async {
                await Future.delayed(const Duration(milliseconds: 1400));
                return false;
              },
            ),
          ),
          const SizedBox(height: 20),

          // Destructive variant
          _DemoRow(
            label: 'Destructive variant',
            child: PulseLoadingButton(
              text: 'Leave Club',

              successText: 'Left club',
              failureText: 'Could not leave',
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
              onPressed: () async {
                await Future.delayed(const Duration(milliseconds: 1400));
                return true;
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoRow extends StatelessWidget {
  const _DemoRow({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.greyDark,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}
