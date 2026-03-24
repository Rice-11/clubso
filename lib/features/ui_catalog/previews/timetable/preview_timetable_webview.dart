import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// 3-phase import flow preview (no actual webview)
enum _ImportPhase { instructions, webview, extracting }

class PreviewTimetableWebview extends StatefulWidget {
  const PreviewTimetableWebview({super.key});

  @override
  State<PreviewTimetableWebview> createState() =>
      _PreviewTimetableWebviewState();
}

class _PreviewTimetableWebviewState
    extends State<PreviewTimetableWebview> {
  _ImportPhase _phase = _ImportPhase.instructions;
  bool _timetableDetected = false;
  int _progressCurrent = 0;
  static const int _progressTotal = 14;
  String _progressWeek = 'Week 1';

  void _openWebView() => setState(() => _phase = _ImportPhase.webview);

  void _simulateDetect() =>
      setState(() => _timetableDetected = true);

  void _startExtraction() {
    setState(() {
      _phase = _ImportPhase.extracting;
      _progressCurrent = 5;
      _progressWeek = 'Week 5: 17 Mar – 23 Mar 2025';
    });
  }

  void _reset() {
    setState(() {
      _phase = _ImportPhase.instructions;
      _timetableDetected = false;
      _progressCurrent = 0;
      _progressWeek = 'Week 1';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sync Timetable'),
        centerTitle: true,
        leading: _phase == _ImportPhase.instructions
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              )
            : IconButton(
                icon: const Icon(Icons.close),
                onPressed:
                    _phase == _ImportPhase.extracting ? null : _reset,
              ),
      ),
      body: switch (_phase) {
        _ImportPhase.instructions => _InstructionsView(
            onOpen: _openWebView,
          ),
        _ImportPhase.webview => _WebviewPlaceholder(
            timetableDetected: _timetableDetected,
            onSimulateDetect: _simulateDetect,
            onExtract: _startExtraction,
          ),
        _ImportPhase.extracting => _ExtractionOverlay(
            current: _progressCurrent,
            total: _progressTotal,
            weekLabel: _progressWeek,
          ),
      },
    );
  }
}

// ── Instructions view ────────────────────────────────────────────────────────

class _InstructionsView extends StatelessWidget {
  const _InstructionsView({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.sync_rounded, size: 56, color: AppColors.brand),
        const SizedBox(height: 16),
        Text(
          'How it works',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        const _StepTile(
          number: '1',
          title: 'Log in to TARUMT Intranet',
          subtitle:
              'An in-app browser will open. Type your credentials normally — '
              'CLUBSO never sees your password.',
        ),
        const SizedBox(height: 12),
        const _StepTile(
          number: '2',
          title: 'Navigate to My Timetable',
          subtitle:
              'Go to Programme → My Timetable. A banner will appear once the '
              'app detects the correct page.',
        ),
        const SizedBox(height: 12),
        const _StepTile(
          number: '3',
          title: 'Tap "Extract Timetable"',
          subtitle:
              'The app navigates each of the 14 weeks automatically and '
              'collects your class schedule.',
        ),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.grey.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lock_outline,
                size: 18,
                color: AppColors.greyDark,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Your credentials stay inside the browser and are never '
                  'stored or sent to CLUBSO servers. Only class data is '
                  'extracted and saved locally on your device.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        FilledButton.icon(
          icon: const Icon(Icons.open_in_browser_rounded),
          label: const Text('Open TARUMT Intranet'),
          onPressed: onOpen,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.brand,
            foregroundColor: AppColors.white,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.number,
    required this.title,
    required this.subtitle,
  });

  final String number;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: AppColors.brand,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Webview placeholder ───────────────────────────────────────────────────────

class _WebviewPlaceholder extends StatelessWidget {
  const _WebviewPlaceholder({
    required this.timetableDetected,
    required this.onSimulateDetect,
    required this.onExtract,
  });

  final bool timetableDetected;
  final VoidCallback onSimulateDetect;
  final VoidCallback onExtract;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      children: [
        // Mock browser content
        Container(
          color: theme.scaffoldBackgroundColor,
          child: Column(
            children: [
              // Mock browser address bar
              Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lock,
                      size: 14,
                      color: AppColors.greyDark,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'web.tarc.edu.my/portal/login.jsp',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.language,
                          size: 64,
                          color: AppColors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'TARUMT Intranet',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'In the real app, the TARUMT intranet website loads here in a secure browser.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (!timetableDetected)
                          OutlinedButton.icon(
                            icon: const Icon(
                                Icons.check_circle_outline),
                            label: const Text(
                                'Simulate: Timetable detected'),
                            onPressed: onSimulateDetect,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Detection banner
        if (timetableDetected)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Material(
              color: AppColors.brand,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: AppColors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Timetable page detected!',
                          style: TextStyle(
                            color: AppColors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onExtract,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.white,
                          backgroundColor:
                              AppColors.white.withValues(alpha: 0.2),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Extract Now →',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Extraction overlay ────────────────────────────────────────────────────────

class _ExtractionOverlay extends StatelessWidget {
  const _ExtractionOverlay({
    required this.current,
    required this.total,
    required this.weekLabel,
  });

  final int current;
  final int total;
  final String weekLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = total > 0 ? current / total : 0.0;

    return Container(
      color: Colors.black.withValues(alpha: 0.6),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_download_outlined,
                size: 40,
                color: AppColors.brand,
              ),
              const SizedBox(height: 16),
              Text(
                'Extracting timetable…',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Week $current of $total',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              if (weekLabel.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  weekLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                    fontSize: 11,
                  ),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor:
                      AppColors.grey.withValues(alpha: 0.4),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.brand),
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${(progress * 100).round()}%',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
