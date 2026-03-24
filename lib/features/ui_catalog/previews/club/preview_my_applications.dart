/// Preview: My Applications — static replica.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────

typedef _ApplicationData = ({
  String clubName,
  String appliedDate,
  String reason,
  String status,
  String? rejectionReason,
});

const _kMockApplications = <_ApplicationData>[
  (
    clubName: 'Computer Science Society',
    appliedDate: '1 Mar 2024',
    reason:
        'I am passionate about technology and want to connect with like-minded students.',
    status: 'pending',
    rejectionReason: null,
  ),
  (
    clubName: 'Photography Club',
    appliedDate: '15 Feb 2024',
    reason: 'Photography is my hobby and I want to grow with a community.',
    status: 'accepted',
    rejectionReason: null,
  ),
  (
    clubName: 'Music Society',
    appliedDate: '10 Jan 2024',
    reason: 'I play guitar and would love to join the music community.',
    status: 'rejected_by_leader',
    rejectionReason: 'We currently have enough guitar players.',
  ),
  (
    clubName: 'Debate Society',
    appliedDate: '5 Dec 2023',
    reason: 'I want to improve my public speaking skills.',
    status: 'expired',
    rejectionReason: null,
  ),
];

Color _statusColor(String status) => switch (status) {
      'pending' => AppColors.warning,
      'approved_pending_student' => AppColors.info,
      'accepted' => AppColors.success,
      'rejected_by_leader' => AppColors.danger,
      'expired' => AppColors.greyDark,
      _ => AppColors.greyDark,
    };

String _statusLabel(String status) => switch (status) {
      'pending' => 'Pending',
      'approved_pending_student' => 'Awaiting Your Acceptance',
      'accepted' => 'Accepted',
      'rejected_by_leader' => 'Rejected',
      'expired' => 'Expired',
      _ => status,
    };

class PreviewMyApplications extends StatelessWidget {
  const PreviewMyApplications({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Applications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _kMockApplications.length,
        itemBuilder: (_, i) => _ApplicationCard(app: _kMockApplications[i]),
      ),
    );
  }
}

class _ApplicationCard extends StatefulWidget {
  const _ApplicationCard({required this.app});

  final _ApplicationData app;

  @override
  State<_ApplicationCard> createState() => _ApplicationCardState();
}

class _ApplicationCardState extends State<_ApplicationCard> {
  void _viewReason() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rejection Reason'),
        content: Text(
          widget.app.rejectionReason?.isNotEmpty == true
              ? widget.app.rejectionReason!
              : 'No reason provided.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Application'),
        content: Text(
          'Cancel your application to ${widget.app.clubName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Cancel Application'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = widget.app.status;
    final color = _statusColor(status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Club name + status badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.app.clubName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Applied ${widget.app.appliedDate}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            if (widget.app.reason.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                widget.app.reason,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],

            // Action row
            if (status == 'approved_pending_student') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                      ),
                      child: const Text('Decline'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {},
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brand,
                        foregroundColor: AppColors.black,
                      ),
                      child: const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ] else if (status == 'pending') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _showCancelDialog,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                  ),
                  child: const Text('Cancel Application'),
                ),
              ),
            ] else if (status == 'rejected_by_leader') ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _viewReason,
                icon: const Icon(Icons.info_outline, size: 16),
                label: const Text('View Reason'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.greyDark,
                ),
              ),
            ] else if (status == 'expired') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {},
                  child: const Text('Re-apply'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
