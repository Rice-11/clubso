/// Static preview of [TimetableWebViewScreen] — 3-phase import flow.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

enum _ImportPhase { instructions, webview, extracting }

class PreviewTimetableWebView extends StatefulWidget {
  const PreviewTimetableWebView({super.key});

  @override
  State<PreviewTimetableWebView> createState() => _PreviewTimetableWebViewState();
}

class _PreviewTimetableWebViewState extends State<PreviewTimetableWebView> {
  _ImportPhase _phase = _ImportPhase.instructions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Import Timetable'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.grey, height: 1),
        ),
      ),
      body: switch (_phase) {
        _ImportPhase.instructions => _InstructionsView(
            onNext: () => setState(() => _phase = _ImportPhase.webview),
          ),
        _ImportPhase.webview => _WebViewMock(
            onDetected: () => setState(() => _phase = _ImportPhase.extracting),
          ),
        _ImportPhase.extracting => const _ExtractingView(),
      },
    );
  }
}

class _InstructionsView extends StatelessWidget {
  const _InstructionsView({required this.onNext});
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.school_rounded, size: 48, color: AppColors.brand),
        const SizedBox(height: 16),
        const Text('Import from TAR UMT Portal',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          "We'll open the student portal in a browser below. Once you navigate to your timetable page, we'll extract it automatically.",
          style: TextStyle(
              fontSize: 14, color: AppColors.greyDark, height: 1.5),
        ),
        const SizedBox(height: 24),
        const _StepRow(1, Icons.login_outlined, 'Log in with your student ID and password'),
        const _StepRow(2, Icons.menu_book_outlined, 'Navigate to Academic → My Timetable'),
        const _StepRow(3, Icons.auto_awesome, 'We detect the page and extract your schedule'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.info.withValues(alpha: 0.08),
            border: Border.all(color: AppColors.info.withValues(alpha: 0.2)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: AppColors.info, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text('URL: web.tarc.edu.my/portal/login.jsp',
                    style: TextStyle(fontSize: 12, color: AppColors.greyDark)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: onNext,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Open Portal',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow(this.step, this.icon, this.description);
  final int step;
  final IconData icon;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.brand.withValues(alpha: 0.12),
            ),
            child: Center(
              child: Text('$step',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(description,
                style: const TextStyle(fontSize: 14, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class _WebViewMock extends StatelessWidget {
  const _WebViewMock({required this.onDetected});
  final VoidCallback onDetected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // URL bar
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.grey.withValues(alpha: 0.05),
            border: Border(bottom: BorderSide(color: AppColors.grey)),
          ),
          child: Row(
            children: [
              Icon(Icons.lock_outline, color: AppColors.greyDark, size: 16),
              const SizedBox(width: 8),
              Text('web.tarc.edu.my/portal/login.jsp',
                  style: TextStyle(fontSize: 13, color: AppColors.greyDark)),
            ],
          ),
        ),
        // WebView placeholder
        Expanded(
          child: Container(
            color: AppColors.grey.withValues(alpha: 0.03),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.web_asset_off_outlined, size: 48, color: AppColors.grey),
                  const SizedBox(height: 12),
                  Text('WebView loads here on device',
                      style: TextStyle(fontSize: 14, color: AppColors.greyDark)),
                  const SizedBox(height: 8),
                  Text('(Static preview)',
                      style: TextStyle(fontSize: 12, color: AppColors.grey)),
                ],
              ),
            ),
          ),
        ),
        // Watching banner
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.brand.withValues(alpha: 0.08),
            border: Border(top: BorderSide(color: AppColors.brand.withValues(alpha: 0.2))),
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome, color: AppColors.brand, size: 18),
              const SizedBox(width: 8),
              Text('Watching for timetable page…',
                  style: TextStyle(
                      fontSize: 13,
                      color: AppColors.brand,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextButton(
            onPressed: onDetected,
            child: Text('Simulate Timetable Detected →',
                style: TextStyle(color: AppColors.brand, fontSize: 14)),
          ),
        ),
      ],
    );
  }
}

class _ExtractingView extends StatelessWidget {
  const _ExtractingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.brand, strokeWidth: 3),
          const SizedBox(height: 24),
          const Text('Extracting your timetable…',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('14 of 18 entries processed',
              style: TextStyle(fontSize: 13, color: AppColors.greyDark)),
        ],
      ),
    );
  }
}
