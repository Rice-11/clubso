/// Static preview of the AppToast pill notification system.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewAppToast extends StatelessWidget {
  const PreviewAppToast({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('App Toast System'),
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
        padding: const EdgeInsets.all(20),
        children: [
          _sectionLabel('TOAST VARIANTS'),
          const SizedBox(height: 12),
          _ToastMock(
            icon: Icons.error_outline,
            color: AppColors.danger,
            message: 'Incorrect email or password',
          ),
          const SizedBox(height: 8),
          _ToastMock(
            icon: Icons.check_circle_outline,
            color: AppColors.success,
            message: 'Profile saved successfully',
          ),
          const SizedBox(height: 8),
          _ToastMock(
            icon: Icons.info_outline,
            color: AppColors.info,
            message: 'Application submitted — awaiting review',
          ),
          const SizedBox(height: 28),

          _sectionLabel('STACKING (3 SIMULTANEOUS)'),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _ToastMock(
                    icon: Icons.error_outline,
                    color: AppColors.danger,
                    message: 'Failed to load events',
                  ),
                ),
                Positioned(
                  top: 56,
                  left: 0,
                  right: 0,
                  child: _ToastMock(
                    icon: Icons.info_outline,
                    color: AppColors.info,
                    message: 'Profile updated',
                  ),
                ),
                Positioned(
                  top: 112,
                  left: 0,
                  right: 0,
                  child: _ToastMock(
                    icon: Icons.check_circle_outline,
                    color: AppColors.success,
                    message: 'Badge earned!',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          _sectionLabel('BEHAVIOUR NOTES'),
          const SizedBox(height: 12),
          for (final note in [
            'Slides in from top with easeOutCubic curve',
            'Auto-dismisses after 2.6 s (max 10 s if re-triggered)',
            'Tapping a toast dismisses it immediately',
            'Same message resets hold timer instead of stacking',
            'Uses Overlay.of(context, rootOverlay: true)',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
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
    );
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.0,
          color: AppColors.greyDark,
        ),
      );
}

class _ToastMock extends StatelessWidget {
  const _ToastMock({
    required this.icon,
    required this.color,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(100),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.white, size: 17),
            const SizedBox(width: 8),
            Text(message,
                style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.3)),
          ],
        ),
      ),
    );
  }
}
