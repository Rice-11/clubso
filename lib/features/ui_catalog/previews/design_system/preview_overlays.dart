import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';

class _ToastSpecimen extends StatelessWidget {
  const _ToastSpecimen(this.label, this.color, this.icon);
  final String label;
  final Color color;
  final IconData icon;

  String _message(String label) {
    if (label == 'Error') return 'Something went wrong. Please try again.';
    if (label == 'Success') return 'Changes saved successfully.';
    return 'Your application is under review.';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
            color: AppColors.greyDark,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: color.withValues(alpha: 0.3)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _message(label),
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class PreviewOverlays extends StatelessWidget {
  const PreviewOverlays({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: dsAppBar('Overlays & Toasts'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DsSection(
            'App Toast',
            rules: [
              'Never SnackBar — always AppToast',
              'Slides from top, auto-dismisses 2600ms',
              'Neutral drop shadow — blurRadius:12, offset:(0,4), alpha:0.18',
            ],
          ),
          DsLightSurface(
            child: Column(
              children: [
                const _ToastSpecimen('Error', AppColors.danger, Icons.error_outline),
                const SizedBox(height: 12),
                const _ToastSpecimen('Success', AppColors.success, Icons.check_circle_outline),
                const SizedBox(height: 12),
                const _ToastSpecimen('Info', AppColors.info, Icons.info_outline),
              ],
            ),
          ),
          DsSection(
            'Modal sheet \u2014 Confirmation',
            rules: [
              'Never AlertDialog — always showModalBottomSheet',
              'Buttons use StadiumBorder — consistent with global button rule',
            ],
          ),
          DsLightSurface(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
                border: Border.all(color: AppColors.grey),
              ),
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.grey,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Leave this club?',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You will lose access to club events and communications. You can reapply later.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.greyDark),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {},
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.black,
                            side: const BorderSide(color: AppColors.grey),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {},
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.danger,
                            foregroundColor: AppColors.white,
                          ),
                          child: const Text('Leave'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
