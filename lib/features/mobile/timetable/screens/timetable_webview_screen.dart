library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/timetable_entry_model.dart';
import '../providers/timetable_providers.dart';

// ── Constants ──────────────────────────────────────────────────────────────

const _kIntranetUrl = 'https://web.tarc.edu.my/portal/login.jsp';
const _kTimetableUrlKeyword = 'timetable';

// ── State machine ──────────────────────────────────────────────────────────

enum _ImportPhase { instructions, webview, extracting }

class TimetableWebViewScreen extends ConsumerStatefulWidget {
  const TimetableWebViewScreen({super.key});

  @override
  ConsumerState<TimetableWebViewScreen> createState() =>
      _TimetableWebViewScreenState();
}

class _TimetableWebViewScreenState
    extends ConsumerState<TimetableWebViewScreen> {
  // ── UI phase ─────────────────────────────────────────────────────────────
  _ImportPhase _phase = _ImportPhase.instructions;
  InAppWebViewController? _webController;
  bool _timetableDetected = false;

  // ── Progress ──────────────────────────────────────────────────────────────
  int _progressCurrent = 0;
  int _progressTotal = 0;
  String _progressWeek = '';

  // ── Extraction state ──────────────────────────────────────────────────────
  bool _isExtracting = false;
  List<String> _weekValues = [];
  List<String> _weekLabels = [];
  int _currentWeekIndex = 0;
  String _semesterLabel = '';
  final List<Map<String, dynamic>> _collectedRaw = [];
  // Guard against onLoadStop firing multiple times for one navigation
  bool _pageHandled = false;

  // ─────────────────────────────────────────────────────────────────────────

  void _openWebView() => setState(() => _phase = _ImportPhase.webview);

  // Step 1: read week list from page, then start iterating
  Future<void> _triggerExtraction() async {
    if (_webController == null) return;

    setState(() {
      _phase = _ImportPhase.extracting;
      _progressCurrent = 0;
      _progressTotal = 0;
      _progressWeek = 'Reading week list…';
      _collectedRaw.clear();
    });

    // Read week options + semester from the current page
    final infoResult = await _webController!.callAsyncJavaScript(
      functionBody: _kGetWeekInfoScript,
    );

    if (!mounted) return;

    if (infoResult == null || infoResult.error != null) {
      _abortExtraction('Could not read week list. Are you on My Timetable?');
      return;
    }

    final info = jsonDecode(infoResult.value as String? ?? '{}')
        as Map<String, dynamic>;
    _weekValues = List<String>.from(info['values'] ?? []);
    _weekLabels = List<String>.from(info['labels'] ?? []);
    _semesterLabel = info['semester'] as String? ?? '';

    if (_weekValues.isEmpty) {
      _abortExtraction('No weeks found in the dropdown.');
      return;
    }

    setState(() => _progressTotal = _weekValues.length);
    _isExtracting = true;
    _currentWeekIndex = 0;
    await _navigateToWeek(0);
  }

  // Navigate the WebView to a specific week by changing the select + submitting
  Future<void> _navigateToWeek(int index) async {
    if (_webController == null) return;
    _pageHandled = false;

    setState(() {
      _progressCurrent = index;
      _progressWeek = _weekLabels[index];
    });

    final weekValue = _weekValues[index];

    // Change the select value, then trigger navigation the way the page expects:
    // 1. dispatch 'change' event (covers onchange handlers / AJAX portals)
    // 2. if no navigation happened, submit the form
    try {
      await _webController!.callAsyncJavaScript(
        functionBody: '''
          const sel = document.querySelector('select');
          if (!sel) return 'no-select';
          sel.value = '$weekValue';

          // Prefer onchange (common in JSP portals)
          if (sel.onchange || sel.getAttribute('onchange')) {
            sel.dispatchEvent(new Event('change', { bubbles: true }));
            return 'change-event';
          }

          // Fall back to form submit
          const form = sel.closest('form') || document.querySelector('form');
          if (form) {
            try { form.requestSubmit(); } catch(e) { form.submit(); }
            return 'form-submit';
          }

          // Last resort: URL param
          const url = new URL(window.location.href);
          url.searchParams.set(sel.name || 'week', '$weekValue');
          window.location.href = url.toString();
          return 'url-nav';
        ''',
      );
    } catch (_) {
      // Ignore — the page navigation may have aborted the JS context
    }
  }

  // Called by onLoadStop whenever a page finishes loading
  Future<void> _handlePageLoad(
    InAppWebViewController controller,
    WebUri? url,
  ) async {
    _webController = controller;
    final urlStr = url?.toString().toLowerCase() ?? '';

    if (!_isExtracting) {
      // Normal browsing — just detect the timetable page
      if (urlStr.contains(_kTimetableUrlKeyword) && !_timetableDetected) {
        setState(() => _timetableDetected = true);
      }
      return;
    }

    // Guard: only process once per navigation
    if (_pageHandled) return;
    if (!urlStr.contains(_kTimetableUrlKeyword)) return;
    _pageHandled = true;

    // Parse this week's page
    final parseResult = await controller.callAsyncJavaScript(
      functionBody: _kParseCurrentPageScript,
    );

    if (parseResult != null && parseResult.error == null) {
      final data = jsonDecode(parseResult.value as String? ?? '{}')
          as Map<String, dynamic>;
      final entries = data['entries'] as List<dynamic>? ?? [];
      _collectedRaw.addAll(entries.cast<Map<String, dynamic>>());
    }

    final next = _currentWeekIndex + 1;
    _currentWeekIndex = next;
    setState(() => _progressCurrent = next);

    if (next < _weekValues.length) {
      await _navigateToWeek(next);
    } else {
      await _finishExtraction();
    }
  }

  Future<void> _finishExtraction() async {
    _isExtracting = false;

    // Build + deduplicate entries
    final seen = <String>{};
    final entries = _collectedRaw
        .map((e) => TimetableEntry.fromJson(e))
        .where((e) => e.subjectCode.isNotEmpty && e.date.isNotEmpty)
        .where((e) {
          final key =
              '${e.subjectCode}_${e.date}_${e.startTime}_${e.sessionType}';
          return seen.add(key);
        })
        .toList();

    try {
      await ref
          .read(timetableProvider.notifier)
          .importEntries(entries, _semesterLabel);

      if (mounted) {
        AppToast.showSuccess(
          context,
          '${entries.length} classes imported across all weeks.',
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        _abortExtraction('Failed to save timetable data.');
      }
    }
  }

  void _abortExtraction(String message) {
    _isExtracting = false;
    setState(() => _phase = _ImportPhase.webview);
    AppToast.showError(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sync Timetable'),
        leading: _phase == _ImportPhase.instructions
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: _phase == _ImportPhase.extracting
                    ? null
                    : () => setState(() {
                          _phase = _ImportPhase.instructions;
                          _timetableDetected = false;
                          _isExtracting = false;
                        }),
              ),
      ),
      body: switch (_phase) {
        _ImportPhase.instructions => _InstructionsView(onOpen: _openWebView),
        _ImportPhase.webview ||
        _ImportPhase.extracting =>
          _WebViewWithOverlay(
            phase: _phase,
            timetableDetected: _timetableDetected,
            progressCurrent: _progressCurrent,
            progressTotal: _progressTotal,
            progressWeek: _progressWeek,
            onExtract: _triggerExtraction,
            onWebViewCreated: (controller) {
              _webController = controller;
            },
            onLoadStop: _handlePageLoad,
          ),
      },
    );
  }
}

// ── Instructions view ──────────────────────────────────────────────────────

class _InstructionsView extends StatelessWidget {
  const _InstructionsView({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(Icons.sync_rounded, size: 56, color: AppColors.brand),
        const SizedBox(height: 16),
        Text(
          'How it works',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        _StepTile(
          number: '1',
          title: 'Log in to TARUMT Intranet',
          subtitle:
              'An in-app browser will open. Type your credentials normally — '
              'CLUBSO never sees your password.',
        ),
        const SizedBox(height: 12),
        _StepTile(
          number: '2',
          title: 'Navigate to My Timetable',
          subtitle:
              'Go to Programme → My Timetable. A banner will appear once the '
              'app detects the correct page.',
        ),
        const SizedBox(height: 12),
        _StepTile(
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
              Icon(Icons.lock_outline, size: 18, color: AppColors.greyDark),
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
        AppFilledButton(
          onPressed: onOpen,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.open_in_browser_rounded),
              SizedBox(width: 8),
              Text('Open TARUMT Intranet'),
            ],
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

// ── WebView with overlay ───────────────────────────────────────────────────

class _WebViewWithOverlay extends StatelessWidget {
  const _WebViewWithOverlay({
    required this.phase,
    required this.timetableDetected,
    required this.progressCurrent,
    required this.progressTotal,
    required this.progressWeek,
    required this.onExtract,
    required this.onWebViewCreated,
    required this.onLoadStop,
  });

  final _ImportPhase phase;
  final bool timetableDetected;
  final int progressCurrent;
  final int progressTotal;
  final String progressWeek;
  final VoidCallback onExtract;
  final void Function(InAppWebViewController) onWebViewCreated;
  final Future<void> Function(InAppWebViewController, WebUri?) onLoadStop;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        InAppWebView(
          initialUrlRequest: URLRequest(url: WebUri(_kIntranetUrl)),
          initialSettings: InAppWebViewSettings(
            javaScriptEnabled: true,
            domStorageEnabled: true,
            databaseEnabled: true,
          ),
          onWebViewCreated: onWebViewCreated,
          onLoadStop: onLoadStop,
        ),
        if (timetableDetected && phase == _ImportPhase.webview)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _DetectionBanner(onExtract: onExtract),
          ),
        if (phase == _ImportPhase.extracting)
          _ExtractionOverlay(
            current: progressCurrent,
            total: progressTotal,
            weekLabel: progressWeek,
          ),
      ],
    );
  }
}

class _DetectionBanner extends StatelessWidget {
  const _DetectionBanner({required this.onExtract});

  final VoidCallback onExtract;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: AppColors.brand,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: AppColors.white,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Timetable page detected!',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: onExtract,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.white,
                  backgroundColor: AppColors.white.withValues(alpha: 0.2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Extract Now →',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
              Icon(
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
                total > 0 ? 'Week $current of $total' : 'Starting…',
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
                  value: progress > 0 ? progress : null,
                  backgroundColor: AppColors.grey.withValues(alpha: 0.4),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.brand),
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                total > 0 ? '${(progress * 100).round()}%' : '',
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

// ── JS: read week dropdown info from the current page ─────────────────────

const _kGetWeekInfoScript = '''
  const sel = document.querySelector('select');
  if (!sel) return JSON.stringify({ error: 'No week selector found.' });

  const options = Array.from(sel.options).filter(o => o.value !== '');
  if (!options.length) return JSON.stringify({ error: 'No week options.' });

  let semester = '';
  for (const el of document.querySelectorAll('strong, b, h4, h5')) {
    const t = el.textContent.trim();
    if (/\\d{6}\\s*Semester/i.test(t)) { semester = t; break; }
  }

  return JSON.stringify({
    values: options.map(o => o.value),
    labels: options.map(o => o.text.trim()),
    semester,
  });
''';

// ── JS: parse the timetable table on the current loaded page ──────────────

const _kParseCurrentPageScript = '''
  const entries = [];

  // ── 1. Locate the main timetable table ───────────────────────────────────
  let timetableTable = null;
  for (const t of document.querySelectorAll('table')) {
    if (/Mon|Tue|Wed|Thu|Fri/i.test(t.textContent)) {
      timetableTable = t;
      break;
    }
  }
  if (!timetableTable) return JSON.stringify({ entries });

  const weekSel = document.querySelector('select');
  const weekLabel = weekSel
    ? (weekSel.options[weekSel.selectedIndex]?.text?.trim() || '')
    : '';

  // ── 2. Build code → subject name map ─────────────────────────────────────
  //
  // Source A: hover tooltips on timetable cells.
  // JSP portals commonly store the full subject name in the <td> title attr
  // or a Bootstrap data-original-title / data-bs-title attribute.
  const codeNameMap = {};

  for (const cell of timetableTable.querySelectorAll('td')) {
    const tip =
      cell.getAttribute('title') ||
      cell.getAttribute('data-original-title') ||
      cell.getAttribute('data-bs-title') ||
      cell.querySelector('[title]')?.getAttribute('title') ||
      cell.querySelector('[data-original-title]')?.getAttribute('data-original-title') || '';
    if (!tip || tip.length < 4) continue;
    const codeM = cell.textContent.match(/([A-Z]{2,5}\\d{4}[A-Z]?)/);
    if (!codeM) continue;
    // Strip "CODE - " prefix if the tooltip contains it.
    let tipName = tip.trim().replace(/^[A-Z]{2,5}\\d{4}[A-Z]?\\s*[-–:]\\s*/i, '').trim();
    // The tooltip often contains full details: "NAME (Session) Lecturer (Venue)".
    // Take only the text before the first '(' to isolate the subject name.
    const pi = tipName.indexOf('(');
    if (pi > 3) tipName = tipName.substring(0, pi).trim();
    if (tipName.length > 3 && !codeNameMap[codeM[1]]) {
      codeNameMap[codeM[1]] = tipName;
    }
  }

  // Source B: other tables on the page (the subject legend often appears as a
  // separate 2-column table: "Subject Code" | "Subject Name").
  for (const t of document.querySelectorAll('table')) {
    if (t === timetableTable) continue;
    for (const row of t.querySelectorAll('tr')) {
      const cells = Array.from(row.querySelectorAll('td'));
      if (cells.length < 2) continue;
      const code = cells[0].textContent.trim();
      const name = cells[1].textContent.trim();
      if (/^[A-Z]{2,5}\\d{4}[A-Z]?\$/.test(code) && name.length > 3 && !codeNameMap[code]) {
        codeNameMap[code] = name;
      }
    }
  }

  // Source C: plain-text "CODE - Subject Name" or "CODE : Subject Name" lines
  // that appear anywhere in the visible page text (common in footer legends).
  if (Object.keys(codeNameMap).length === 0) {
    const bodyText = (document.body.innerText || '').replace(/[ \\t]+/g, ' ');
    const legendRe = /([A-Z]{2,5}\\d{4}[A-Z]?)\\s*[-–:]\\s*([A-Za-z][A-Za-z0-9 &,().\\/]{3,80})/g;
    let lm;
    while ((lm = legendRe.exec(bodyText)) !== null) {
      const code = lm[1];
      const name = lm[2].trim().replace(/\\s+/g, ' ');
      if (!codeNameMap[code]) codeNameMap[code] = name;
    }
  }

  // ── 3. Parse rows ─────────────────────────────────────────────────────────
  let currentDate = null;

  for (const row of timetableTable.querySelectorAll('tr')) {
    const cells = Array.from(row.querySelectorAll('td'));
    if (!cells.length) continue;

    const firstText = cells[0].textContent.trim();
    const dateMatch = firstText.match(/(\\d{4}-\\d{2}-\\d{2})/);
    if (dateMatch) currentDate = dateMatch[1];
    if (!currentDate) continue;

    for (let i = 1; i < cells.length; i++) {
      const cell = cells[i];
      const raw = (cell.innerText || cell.textContent || '').trim();
      if (raw.length < 8) continue;

      const subjectMatch = raw.match(/([A-Z]{2,5}\\d{4}[A-Z]?)\\s*\\(([A-Z])\\)/);
      if (!subjectMatch) continue;

      const timeMatch = raw.match(
        /(\\d{1,2}:\\d{2}\\s*[AP]M)\\s*[-\\u2013]\\s*(\\d{1,2}:\\d{2}\\s*[AP]M)/i
      );
      if (!timeMatch) continue;

      const lines = raw.split(/[\\n\\r]/).map(l => l.trim()).filter(l => l.length > 0);
      const sIdx = lines.findIndex(l => /[A-Z]{2,5}\\d{4}/.test(l));
      const tIdx = lines.findIndex(l => /\\d{1,2}:\\d{2}\\s*[AP]M/i.test(l));
      const mid  = (sIdx >= 0 && tIdx > sIdx + 1) ? lines.slice(sIdx + 1, tIdx) : [];

      const repMatch = raw.match(/[Rr]eplac\\w*\\s+class\\s+for\\s+(\\d{4}-\\d{2}-\\d{2})/);

      entries.push({
        subjectCode:   subjectMatch[1],
        subjectName:   codeNameMap[subjectMatch[1]] || '',
        sessionType:   subjectMatch[2],
        venue:         mid[0] || '',
        lecturer:      mid[1] || '',
        date:          currentDate,
        startTime:     timeMatch[1].trim(),
        endTime:       timeMatch[2].trim(),
        isReplacement: !!repMatch,
        replacesDate:  repMatch ? repMatch[1] : null,
        week:          weekLabel,
      });
    }
  }

  return JSON.stringify({ entries });
''';
