/// Preview of the Check-In success overlay from [DigitalIdScreen].
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewCheckinOverlay extends StatefulWidget {
  const PreviewCheckinOverlay({super.key});

  @override
  State<PreviewCheckinOverlay> createState() => _PreviewCheckinOverlayState();
}

class _PreviewCheckinOverlayState extends State<PreviewCheckinOverlay> {
  bool _showOverlay = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        title: const Text('Check-In Overlay'),
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        children: [
          // Mock ID card stub background
          Center(
            child: Opacity(
              opacity: 0.4,
              child: Container(
                width: 320,
                height: 200,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.12)),
                ),
                child: Center(
                  child: Text('Digital ID Card',
                      style: TextStyle(
                          fontSize: 13,
                          color: AppColors.white.withValues(alpha: 0.4))),
                ),
              ),
            ),
          ),
          // Overlay or dismissed state
          if (_showOverlay)
            _CheckedInOverlay(
              onDismiss: () => setState(() => _showOverlay = false),
            )
          else
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_outline,
                      size: 48, color: AppColors.success),
                  const SizedBox(height: 12),
                  Text('Overlay dismissed',
                      style: TextStyle(fontSize: 16, color: AppColors.white)),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => setState(() => _showOverlay = true),
                    child: Text('Show again',
                        style: TextStyle(color: AppColors.brand)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CheckedInOverlay extends StatelessWidget {
  const _CheckedInOverlay({required this.onDismiss});
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black87,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: AppColors.brand,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: AppColors.black, size: 56),
            ),
            const SizedBox(height: 24),
            Text('Checked In!',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    )),
            const SizedBox(height: 8),
            Text('Annual Hackathon 2025',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.grey)),
            const SizedBox(height: 32),
            TextButton(
              onPressed: onDismiss,
              child: Text('Dismiss (preview)',
                  style: TextStyle(
                      color: AppColors.white.withValues(alpha: 0.6),
                      fontSize: 15)),
            ),
          ],
        ),
      ),
    );
  }
}
