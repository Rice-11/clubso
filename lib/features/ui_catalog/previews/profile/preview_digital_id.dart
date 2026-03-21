/// Static preview of [DigitalIdScreen] — black bg, flip card, check-in overlay.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewDigitalId extends StatefulWidget {
  const PreviewDigitalId({super.key});

  @override
  State<PreviewDigitalId> createState() => _PreviewDigitalIdState();
}

class _PreviewDigitalIdState extends State<PreviewDigitalId> {
  bool _showFront = true;
  bool _showOverlay = false;

  void _triggerCheckIn() {
    setState(() => _showOverlay = true);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showOverlay = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        title: const Text('Digital Student ID'),
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.check_circle_outline, color: Colors.amber),
            tooltip: 'Demo Check-In',
            onPressed: _triggerCheckIn,
          ),
        ],
      ),
      body: Stack(
        children: [
          Center(
            child: _IdCard(
              showFront: _showFront,
              onFlip: () => setState(() => _showFront = !_showFront),
            ),
          ),
          if (_showOverlay)
            _CheckedInOverlay(
              onDismiss: () => setState(() => _showOverlay = false),
            ),
        ],
      ),
    );
  }
}

class _IdCard extends StatelessWidget {
  const _IdCard({required this.showFront, required this.onFlip});

  final bool showFront;
  final VoidCallback onFlip;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onFlip,
      child: Container(
        width: 320,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.white.withValues(alpha: 0.12)),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: showFront
              ? const _CardFront(key: ValueKey('front'))
              : const _CardBack(key: ValueKey('back')),
        ),
      ),
    );
  }
}

class _CardFront extends StatelessWidget {
  const _CardFront({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.school_rounded, color: AppColors.white.withValues(alpha: 0.8), size: 24),
              const SizedBox(width: 8),
              Text(
                'TAR UMT',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.white.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.brand,
            child: Text('AR',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white)),
          ),
          const SizedBox(height: 12),
          Text('Ahmad Razif',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white)),
          const SizedBox(height: 4),
          Text('23001234',
              style: TextStyle(
                  fontSize: 13,
                  color: AppColors.white.withValues(alpha: 0.6))),
          const SizedBox(height: 24),
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Icon(Icons.qr_code_scanner_rounded,
                  size: 120, color: AppColors.black),
            ),
          ),
          const SizedBox(height: 16),
          Text('Tap to flip',
              style: TextStyle(
                  fontSize: 11, color: AppColors.white.withValues(alpha: 0.4))),
        ],
      ),
    );
  }
}

class _CardBack extends StatelessWidget {
  const _CardBack({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('STUDENT INFORMATION',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white.withValues(alpha: 0.5),
                  letterSpacing: 1.5)),
          const SizedBox(height: 20),
          _InfoRow('Programme', 'Bachelor of Computer Science'),
          _InfoRow('Year of Study', 'Year 3'),
          _InfoRow('Faculty', 'Faculty of Computing & IT'),
          _InfoRow('Intake', 'March 2023'),
          const SizedBox(height: 24),
          Divider(color: AppColors.white.withValues(alpha: 0.1)),
          const SizedBox(height: 12),
          Text('Tap to flip back',
              style: TextStyle(
                  fontSize: 11, color: AppColors.white.withValues(alpha: 0.4))),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: TextStyle(
                    fontSize: 12, color: AppColors.white.withValues(alpha: 0.5))),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.white.withValues(alpha: 0.85))),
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
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700, color: AppColors.white)),
            const SizedBox(height: 8),
            Text('Annual Hackathon 2025',
                style: TextStyle(fontSize: 16, color: AppColors.grey)),
            const SizedBox(height: 32),
            TextButton(
              onPressed: onDismiss,
              child: Text('Dismiss',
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
