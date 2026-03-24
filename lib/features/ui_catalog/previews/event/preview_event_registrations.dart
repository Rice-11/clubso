/// Preview: Event Registrations — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

// ─────────────────────────────────────────
// Mock data
// ─────────────────────────────────────────

class _MockReg {
  const _MockReg({
    required this.name,
    required this.studentId,
    required this.section,
    this.checkedIn = false,
    this.isDisputed = false,
    this.disputeReason,
  });

  final String name;
  final String studentId;
  final String section; // 'dispute' | 'dispute_resolved' | 'registered' | 'attended' | 'waitlist'
  final bool checkedIn;
  final bool isDisputed;
  final String? disputeReason;
}

const _kRegs = [
  _MockReg(
    name: 'Ahmad Farhan',
    studentId: '22WMR12345',
    section: 'dispute',
    isDisputed: true,
    disputeReason: 'I was present but was not marked.',
  ),
  _MockReg(
    name: 'Sarah Lee',
    studentId: '22WMR54321',
    section: 'dispute_resolved',
    disputeReason: 'Said they checked in but system didn\'t record it.',
  ),
  _MockReg(
    name: 'Muhammad Ali',
    studentId: '21WMR11111',
    section: 'registered',
  ),
  _MockReg(
    name: 'Priya Rajan',
    studentId: '21WMR22222',
    section: 'registered',
  ),
  _MockReg(
    name: 'Tan Wei Jie',
    studentId: '23WMR33333',
    section: 'attended',
    checkedIn: true,
  ),
  _MockReg(
    name: 'Nurul Ain',
    studentId: '23WMR44444',
    section: 'attended',
    checkedIn: true,
  ),
  _MockReg(
    name: 'Kevin Lim',
    studentId: '24WMR55555',
    section: 'waitlist',
  ),
];

// ─────────────────────────────────────────
// Screen
// ─────────────────────────────────────────

class PreviewEventRegistrations extends StatefulWidget {
  const PreviewEventRegistrations({super.key});

  @override
  State<PreviewEventRegistrations> createState() =>
      _PreviewEventRegistrationsState();
}

class _PreviewEventRegistrationsState extends State<PreviewEventRegistrations> {
  bool _disputeDismissed = false;

  @override
  Widget build(BuildContext context) {
    final disputes = _disputeDismissed
        ? <_MockReg>[]
        : _kRegs.where((r) => r.section == 'dispute').toList();
    final resolvedDisputes =
        _kRegs.where((r) => r.section == 'dispute_resolved').toList();
    final registered = _kRegs.where((r) => r.section == 'registered').toList();
    final attended = _kRegs.where((r) => r.section == 'attended').toList();
    final waitlist = _kRegs.where((r) => r.section == 'waitlist').toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrations'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        children: [
          // ── Disputes ─────────────────────────────────────────────
          if (disputes.isNotEmpty) ...[
            _DisputeSectionHeader(count: disputes.length),
            ...disputes.map(
              (r) => _DisputeTile(
                reg: r,
                onDismiss: () =>
                    setState(() => _disputeDismissed = true),
                onDeleteAndResolve: () =>
                    setState(() => _disputeDismissed = true),
              ),
            ),
            const Divider(height: 24),
          ],

          // ── Resolved disputes ─────────────────────────────────────
          if (resolvedDisputes.isNotEmpty)
            _ResolvedDisputesSection(disputes: resolvedDisputes),

          // ── Registered ───────────────────────────────────────────
          if (registered.isNotEmpty) ...[
            _SectionHeader(title: 'Registered', count: registered.length),
            ...registered.map((r) => _RegTile(reg: r)),
          ],

          // ── Attended ─────────────────────────────────────────────
          if (attended.isNotEmpty) ...[
            _SectionHeader(title: 'Attended', count: attended.length),
            ...attended.map((r) => _RegTile(reg: r)),
          ],

          // ── Waitlist ─────────────────────────────────────────────
          if (waitlist.isNotEmpty) ...[
            _SectionHeader(title: 'Waitlist', count: waitlist.length),
            ...waitlist.map((r) => _RegTile(reg: r)),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Dispute section header
// ─────────────────────────────────────────

class _DisputeSectionHeader extends StatelessWidget {
  const _DisputeSectionHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          const Icon(Icons.flag, size: 15, color: AppColors.warning),
          const SizedBox(width: 6),
          Text(
            'Check-in Disputes ($count)',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.warning,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Dispute tile with actions
// ─────────────────────────────────────────

class _DisputeTile extends StatelessWidget {
  const _DisputeTile({
    required this.reg,
    required this.onDismiss,
    required this.onDeleteAndResolve,
  });

  final _MockReg reg;
  final VoidCallback onDismiss;
  final VoidCallback onDeleteAndResolve;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.warning.withValues(alpha: 0.15),
              child: Text(
                reg.name[0].toUpperCase(),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.warning,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          reg.name,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const Icon(Icons.flag, color: AppColors.warning, size: 16),
                    ],
                  ),
                  Text(
                    reg.studentId,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: AppColors.greyDark),
                  ),
                  if (reg.disputeReason != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '"${reg.disputeReason}"',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.warning,
                        fontStyle: FontStyle.italic,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 2),
                  Text(
                    'Filed 15 Mar, 18:32',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onDismiss,
                          icon: const Icon(Icons.check_circle_outline, size: 16),
                          label: const Text('Dismiss'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.greyDark,
                            side: const BorderSide(color: AppColors.grey),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            textStyle: const TextStyle(fontSize: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onDeleteAndResolve,
                          icon: const Icon(Icons.delete_sweep_outlined, size: 16),
                          label: const Text('Delete & Resolve'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: BorderSide(
                              color: AppColors.danger.withValues(alpha: 0.5),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            textStyle: const TextStyle(fontSize: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Resolved disputes section
// ─────────────────────────────────────────

class _ResolvedDisputesSection extends StatelessWidget {
  const _ResolvedDisputesSection({required this.disputes});

  final List<_MockReg> disputes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: const Icon(Icons.flag_outlined, size: 18, color: AppColors.greyDark),
      title: Text(
        'Resolved Disputes (${disputes.length})',
        style: theme.textTheme.labelLarge?.copyWith(
          color: AppColors.greyDark,
          fontWeight: FontWeight.bold,
        ),
      ),
      initiallyExpanded: false,
      children: disputes
          .map(
            (r) => Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.grey.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.grey.withValues(alpha: 0.3)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.grey.withValues(alpha: 0.15),
                      child: Text(
                        r.name[0].toUpperCase(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.greyDark,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  r.name,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.greyDark,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.check_circle_outline,
                                color: AppColors.success,
                                size: 16,
                              ),
                            ],
                          ),
                          Text(
                            r.studentId,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: AppColors.greyDark),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Resolved 16 Mar, 09:10',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.success,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

// ─────────────────────────────────────────
// Section header
// ─────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        '$title ($count)',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.greyDark,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Registration row
// ─────────────────────────────────────────

class _RegTile extends StatelessWidget {
  const _RegTile({required this.reg});

  final _MockReg reg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.brandLight,
        child: Text(
          reg.name[0].toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.brand,
            fontSize: 12,
          ),
        ),
      ),
      title: Text(reg.name, style: theme.textTheme.bodyMedium),
      subtitle: Text(
        reg.studentId,
        style: theme.textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
      ),
      trailing: reg.checkedIn
          ? const Icon(Icons.check_circle, color: AppColors.success, size: 20)
          : null,
    );
  }
}
