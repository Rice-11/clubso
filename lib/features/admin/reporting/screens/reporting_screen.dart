/// Reporting Screen — Report Generation & Management.
///
/// Allows admins to select and generate three report templates:
/// 1. Executive Summary — KPIs and engagement overview
/// 2. Club Health Report — Health rankings and ecosystem analysis
/// 3. Event Analytics — Attendance and venue utilization
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/reporting_providers.dart';
import '../services/report_generator_service.dart';

// ── Design tokens ────────────────────────────────────────────────────────────

const _kCardBg = Color(0xFF1B2B29); // dark sage
const _kBorder = Color(0xFF2D3F3C); // dark sage + lighter
const _kText = Color(0xFFF8F9FA); // white
const _kSubtext = Color(0xFFC8CCCE); // light grey

/// Reporting screen for generating and managing reports.
class ReportingScreen extends ConsumerWidget {
  const ReportingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentReports = ref.watch(recentReportsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────────────────
            _buildHeader(context),
            const SizedBox(height: 28),

            // ── Template cards ────────────────────────────────────
            _buildTemplatesSection(context, ref),
            const SizedBox(height: 32),

            // ── Recent reports section ────────────────────────────
            if (recentReports.isNotEmpty)
              _buildRecentReportsSection(context, recentReports),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.assessment_rounded,
              size: 28,
              color: AppColors.brand,
            ),
            const SizedBox(width: 12),
            Text(
              'Reporting',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: _kText,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Generate comprehensive reports on club activity, health, and engagement',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: _kSubtext,
              ),
        ),
      ],
    );
  }

  Widget _buildTemplatesSection(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Available Reports',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
        ),
        const SizedBox(height: 12),
        Text(
          'Select a report type to generate a PDF for your records.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: _kSubtext,
              ),
        ),
        const SizedBox(height: 20),
        // Three-column grid on desktop, single column on mobile
        LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 800;
            return GridView.count(
              crossAxisCount: isMobile ? 1 : 3,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: ReportTemplate.values
                  .map(
                    (template) => _TemplateCard(
                      template: template,
                      onGenerate: () =>
                          _handleGenerate(context, ref, template),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  void _handleGenerate(
    BuildContext context,
    WidgetRef ref,
    ReportTemplate template,
  ) async {
    try {
      // Show loading indicator
      if (context.mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            content: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(width: 16),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Generating Report',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Please wait...',
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              color: _kSubtext,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }

      // Generate based on template
      switch (template) {
        case ReportTemplate.executiveSummary:
          await ReportGeneratorService.generateExecutiveSummary(
              context, ref);
          break;
        case ReportTemplate.clubHealth:
          await ReportGeneratorService.generateClubHealthReport(context, ref);
          break;
        case ReportTemplate.eventAnalytics:
          await ReportGeneratorService.generateEventAnalytics(context, ref);
          break;
      }

      if (context.mounted) {
        Navigator.of(context).pop(); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.white,
                ),
                const SizedBox(width: 12),
                Text('${template.displayName} generated successfully.'),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate report: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  Widget _buildRecentReportsSection(
    BuildContext context,
    List<ReportEntry> reports,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Reports',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          color: _kCardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(
              color: _kBorder,
            ),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: reports.length,
            separatorBuilder: (_, __) => const Divider(
              height: 1,
              color: _kBorder,
            ),
            itemBuilder: (context, index) {
              final report = reports[index];
              return ListTile(
                leading: Text(
                  report.template.icon,
                  style: const TextStyle(fontSize: 20),
                ),
                title: Text(
                  report.template.displayName,
                  style: const TextStyle(color: _kText),
                ),
                subtitle: Text(
                  'Generated by ${report.generatedBy}',
                  style: const TextStyle(fontSize: 12, color: _kSubtext),
                ),
                trailing: Text(
                  _formatDate(report.generatedAt),
                  style: const TextStyle(
                    color: _kSubtext,
                    fontSize: 12,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';

    return '${dt.month}/${dt.day}/${dt.year}';
  }
}

// ── Template Card ──────────────────────────────────────────────────────────

class _TemplateCard extends StatefulWidget {
  const _TemplateCard({
    required this.template,
    required this.onGenerate,
  });

  final ReportTemplate template;
  final VoidCallback onGenerate;

  @override
  State<_TemplateCard> createState() => _TemplateCardState();
}

class _TemplateCardState extends State<_TemplateCard> {
  bool _isGenerating = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _isGenerating ? null : widget.onGenerate,
      child: Container(
        decoration: BoxDecoration(
          color: _kCardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _kBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _getTemplateColor(widget.template)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    widget.template.icon,
                    style: const TextStyle(fontSize: 28),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Title
              Text(
                widget.template.displayName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _kText,
                ),
              ),
              const SizedBox(height: 6),

              // Description
              Expanded(
                child: Text(
                  widget.template.description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: _kSubtext,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Generate button
              SizedBox(
                width: double.infinity,
                height: 36,
                child: FilledButton(
                  onPressed: _isGenerating ? null : widget.onGenerate,
                  style: FilledButton.styleFrom(
                    backgroundColor: _getTemplateColor(widget.template),
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor:
                        _getTemplateColor(widget.template)
                            .withValues(alpha: 0.4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: _isGenerating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Text('Generate PDF'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getTemplateColor(ReportTemplate template) {
    return switch (template) {
      ReportTemplate.executiveSummary => const Color(0xFF3B82F6), // blue
      ReportTemplate.clubHealth => const Color(0xFFEF4444), // red
      ReportTemplate.eventAnalytics => const Color(0xFF10B981), // green
    };
  }
}
