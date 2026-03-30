/// Static preview of [LeaderApplicationsScreen] — list + tappable detail sheet.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────

typedef _AppData = ({
  String id,
  String applicantName,
  String programme,
  int yearOfStudy,
  String appliedDate,
  String expiryLabel,
  String reason,
  String? commitmentLevel,
  String? desiredRole,
  List<String> skillTags,
  String? portfolioUrl,
});

const _kApps = <_AppData>[
  (
    id: 'app-001',
    applicantName: 'Ahmad Faiz',
    programme: 'Bachelor of CS',
    yearOfStudy: 2,
    appliedDate: '1 Mar 2024',
    expiryLabel: 'Expires in 8 days',
    reason:
        'I am deeply passionate about technology and want to contribute to the CS Society by organising hackathons and workshops.',
    commitmentLevel: 'moderate',
    desiredRole: 'committee',
    skillTags: ['Flutter', 'Python', 'UI/UX'],
    portfolioUrl: 'https://github.com/ahmadFaiz',
  ),
  (
    id: 'app-002',
    applicantName: 'Sarah Lim',
    programme: 'Bachelor of IT',
    yearOfStudy: 3,
    appliedDate: '5 Mar 2024',
    expiryLabel: 'Expires in 12 days',
    reason:
        'I love competitive programming and would like to organise competitive coding events.',
    commitmentLevel: 'dedicated',
    desiredRole: 'member',
    skillTags: ['C++', 'Competitive Programming'],
    portfolioUrl: null,
  ),
  (
    id: 'app-003',
    applicantName: 'Raj Kumar',
    programme: 'Diploma in CS',
    yearOfStudy: 1,
    appliedDate: '8 Mar 2024',
    expiryLabel: 'Expires tomorrow',
    reason:
        'I want to learn and grow with CS enthusiasts in the university.',
    commitmentLevel: 'casual',
    desiredRole: null,
    skillTags: [],
    portfolioUrl: null,
  ),
];

String _commitmentLabel(String? v) => switch (v) {
      'casual' => 'Casual · 1–2 hrs/wk',
      'moderate' => 'Moderate · 3–5 hrs/wk',
      'dedicated' => 'Dedicated · 5+ hrs/wk',
      _ => 'Not specified',
    };

String _roleLabel(String? v) => switch (v) {
      'member' => 'General Member',
      'committee' => 'Committee Member',
      'secretary' => 'Secretary',
      'treasurer' => 'Treasurer',
      'vice_president' => 'Vice President',
      'president' => 'President',
      _ => 'No preference',
    };

Color _expiryColor(String label) {
  if (label.contains('tomorrow') || label.contains('today')) {
    return AppColors.warning;
  }
  if (label.startsWith('Expired')) return AppColors.danger;
  return AppColors.greyDark;
}

class PreviewLeaderApplications extends StatelessWidget {
  const PreviewLeaderApplications({super.key});

  void _openDetail(BuildContext context, _AppData app) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ApplicationDetailSheet(app: app),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Applications (${_kApps.length})'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: _kApps.length,
        itemBuilder: (_, i) => _ApplicationSummaryCard(
          app: _kApps[i],
          onTap: () => _openDetail(context, _kApps[i]),
        ),
      ),
    );
  }
}

// ── Summary card ──────────────────────────────────────────────────────────────

class _ApplicationSummaryCard extends StatelessWidget {
  const _ApplicationSummaryCard({required this.app, required this.onTap});

  final _AppData app;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final expiryColor = _expiryColor(app.expiryLabel);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.brandLight,
                    child: Text(
                      app.applicantName[0].toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.brand,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.applicantName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '${app.programme} · Year ${app.yearOfStudy}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.greyDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: expiryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      app.expiryLabel,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: expiryColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.grey,
                    size: 20,
                  ),
                ],
              ),
              if (app.reason.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  app.reason,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? AppColors.white.withValues(alpha: 0.7)
                        : AppColors.black.withValues(alpha: 0.6),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Detail bottom sheet ───────────────────────────────────────────────────────

class _ApplicationDetailSheet extends StatefulWidget {
  const _ApplicationDetailSheet({required this.app});

  final _AppData app;

  @override
  State<_ApplicationDetailSheet> createState() =>
      _ApplicationDetailSheetState();
}

class _ApplicationDetailSheetState extends State<_ApplicationDetailSheet> {
  bool _isApproving = false;
  bool _isRejecting = false;
  bool _done = false;
  String? _outcome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = widget.app;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Column(
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Applicant header
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.brandLight,
                        child: Text(
                          app.applicantName[0],
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.brand,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            app.applicantName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${app.programme} · Year ${app.yearOfStudy}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.greyDark,
                            ),
                          ),
                          Text(
                            'Applied ${app.appliedDate}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.greyDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  _DetailSection(
                    title: 'Motivation',
                    child: Text(
                      app.reason,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  _DetailSection(
                    title: 'Commitment Level',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 16,
                          color: AppColors.greyDark,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _commitmentLabel(app.commitmentLevel),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  _DetailSection(
                    title: 'Desired Role',
                    child: Text(
                      _roleLabel(app.desiredRole),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  if (app.skillTags.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _DetailSection(
                      title: 'Skills',
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: app.skillTags.map((s) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.brand.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              s,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.brand,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  if (app.portfolioUrl != null) ...[
                    const SizedBox(height: 16),
                    _DetailSection(
                      title: 'Portfolio',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.link_rounded,
                            size: 16,
                            color: AppColors.brand,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            app.portfolioUrl!,
                            style: const TextStyle(
                              color: AppColors.brand,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 28),

                  if (_done)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: (_outcome == 'approved'
                                ? AppColors.success
                                : AppColors.danger)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _outcome == 'approved'
                                ? Icons.check_circle_outline
                                : Icons.cancel_outlined,
                            color: _outcome == 'approved'
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _outcome == 'approved'
                                ? 'Application Approved'
                                : 'Application Rejected',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _outcome == 'approved'
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isApproving || _isRejecting
                                ? null
                                : () {
                                    setState(() => _isRejecting = true);
                                    Future.delayed(
                                      const Duration(milliseconds: 600),
                                      () {
                                        if (mounted) {
                                          setState(() {
                                            _isRejecting = false;
                                            _done = true;
                                            _outcome = 'rejected';
                                          });
                                        }
                                      },
                                    );
                                  },
                            icon: _isRejecting
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.danger,
                                    ),
                                  )
                                : const Icon(Icons.close),
                            label: const Text('Reject'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              side: const BorderSide(color: AppColors.danger),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _isApproving || _isRejecting
                                ? null
                                : () {
                                    setState(() => _isApproving = true);
                                    Future.delayed(
                                      const Duration(milliseconds: 600),
                                      () {
                                        if (mounted) {
                                          setState(() {
                                            _isApproving = false;
                                            _done = true;
                                            _outcome = 'approved';
                                          });
                                        }
                                      },
                                    );
                                  },
                            icon: _isApproving
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.black,
                                    ),
                                  )
                                : const Icon(Icons.check),
                            label: const Text('Approve'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.brand,
                              foregroundColor: AppColors.black,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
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

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.labelMedium?.copyWith(
            color: AppColors.greyDark,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
