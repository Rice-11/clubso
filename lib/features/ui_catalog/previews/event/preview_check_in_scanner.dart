/// Preview: QR Check-In Scanner — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewCheckInScanner extends StatefulWidget {
  const PreviewCheckInScanner({super.key});

  @override
  State<PreviewCheckInScanner> createState() => _PreviewCheckInScannerState();
}

class _PreviewCheckInScannerState extends State<PreviewCheckInScanner> {
  bool _showSuccess = false;
  bool _showError = false;

  void _simulateSuccess() {
    setState(() {
      _showSuccess = true;
      _showError = false;
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showSuccess = false);
    });
  }

  void _simulateError() {
    setState(() {
      _showError = true;
      _showSuccess = false;
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showError = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Check-Ins'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () {},
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
      body: Stack(
        children: [
          // ── Simulated camera viewfinder ───────────────────────────
          Container(
            width: double.infinity,
            height: double.infinity,
            color: const Color(0xFF1A1A1A),
            child: const Center(
              child: Icon(
                Icons.qr_code_scanner,
                size: 120,
                color: Color(0xFF444444),
              ),
            ),
          ),

          // ── Scan frame ────────────────────────────────────────────
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.brand, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),

          // ── Instruction label ─────────────────────────────────────
          Positioned(
            bottom: 120,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Point at student\'s Digital ID QR',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),

          // ── Demo tap targets ──────────────────────────────────────
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _DemoButton(
                  label: 'Simulate Success',
                  color: AppColors.brand,
                  onTap: _simulateSuccess,
                ),
                const SizedBox(width: 12),
                _DemoButton(
                  label: 'Simulate Error',
                  color: AppColors.danger,
                  onTap: _simulateError,
                ),
              ],
            ),
          ),

          // ── Result overlay ────────────────────────────────────────
          if (_showSuccess)
            const Center(
              child: _ResultOverlay(success: true, message: 'Checked in!'),
            ),
          if (_showError)
            const Center(
              child: _ResultOverlay(
                  success: false, message: 'Not registered for this event'),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Demo button (overlaid on the scanner)
// ─────────────────────────────────────────

class _DemoButton extends StatelessWidget {
  const _DemoButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color == AppColors.brand ? AppColors.black : AppColors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Result overlay
// ─────────────────────────────────────────

class _ResultOverlay extends StatelessWidget {
  const _ResultOverlay({required this.success, required this.message});

  final bool success;
  final String message;

  @override
  Widget build(BuildContext context) {
    final color = success ? AppColors.brand : AppColors.danger;
    final icon = success ? Icons.check_circle : Icons.error_outline;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 40),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black26)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: success ? AppColors.black : AppColors.white,
            size: 28,
          ),
          const SizedBox(width: 12),
          Text(
            message,
            style: TextStyle(
              color: success ? AppColors.black : AppColors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
