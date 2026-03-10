library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/club_application_model.dart';
import '../providers/providers.dart';
import '../repositories/club_repository.dart';
import '../../profile/providers/profile_provider.dart';

class MyApplicationsScreen extends ConsumerWidget {
  const MyApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).profile;
    final theme = Theme.of(context);

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Applications')),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
      );
    }

    final appsAsync = ref.watch(myApplicationsProvider(profile.profileId));

    return Scaffold(
      appBar: AppBar(title: const Text('My Applications')),
      body: appsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (e, _) => Center(
          child: Text(
            'Failed to load applications',
            style: theme.textTheme.bodyLarge,
          ),
        ),
        data: (apps) => apps.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.inbox_outlined,
                      size: 64,
                      color: AppColors.grey,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No applications yet',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: apps.length,
                itemBuilder: (_, i) => _ApplicationCard(
                  app: apps[i],
                  profileId: profile.profileId,
                ),
              ),
      ),
    );
  }
}

// ── Per-card widget with wired actions ───────────────────────────────────

class _ApplicationCard extends ConsumerStatefulWidget {
  const _ApplicationCard({required this.app, required this.profileId});

  final ClubApplicationModel app;
  final String profileId;

  @override
  ConsumerState<_ApplicationCard> createState() => _ApplicationCardState();
}

class _ApplicationCardState extends ConsumerState<_ApplicationCard> {
  bool _isLoading = false;

  void _refresh() => ref.invalidate(myApplicationsProvider(widget.profileId));

  // Accept an approved_pending_student application → creates membership
  Future<void> _accept() async {
    setState(() => _isLoading = true);
    try {
      await ClubRepository.instance.acceptApplication(widget.app.id);
      _refresh();
      if (mounted) {
        AppToast.showSuccess(context, 'Welcome to the club!');
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to accept: $e');
        setState(() => _isLoading = false);
      }
    }
  }

  // Decline an approved_pending_student application
  Future<void> _decline() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Decline Invitation'),
        content: const Text(
          'Decline this membership offer? You can re-apply later.',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => ctx.pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Decline'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await ClubRepository.instance.declineApplication(widget.app.id);
      _refresh();
      if (mounted) AppToast.showInfo(context, 'Invitation declined');
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to decline: $e');
        setState(() => _isLoading = false);
      }
    }
  }

  // Cancel a pending application
  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Application'),
        content: Text(
          'Cancel your application to ${widget.app.clubName ?? "this club"}?',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => ctx.pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Cancel Application'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await ClubRepository.instance.cancelApplication(widget.app.id);
      _refresh();
      if (mounted) AppToast.showInfo(context, 'Application cancelled');
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to cancel: $e');
        setState(() => _isLoading = false);
      }
    }
  }

  // Show rejection reason in a dialog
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
          TextButton(onPressed: () => ctx.pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = widget.app.effectiveStatus;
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
                    widget.app.clubName ?? 'Club',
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
                    status.displayLabel,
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
              'Applied ${DateFormat('d MMM yyyy').format(widget.app.appliedAt)}',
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

            // ── Action row ──────────────────────────────────────────
            if (!_isLoading) ...[
              // approved_pending_student → Accept / Decline
              if (status == ApplicationStatus.approvedPendingStudent) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _decline,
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
                        onPressed: _accept,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brand,
                          foregroundColor: AppColors.black,
                        ),
                        child: const Text('Accept'),
                      ),
                    ),
                  ],
                ),
              ]
              // pending → Cancel
              else if (status == ApplicationStatus.pending) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _cancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                    ),
                    child: const Text('Cancel Application'),
                  ),
                ),
              ]
              // rejected_by_leader → View Reason
              else if (status == ApplicationStatus.rejectedByLeader) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _viewReason,
                  icon: const Icon(Icons.info_outline, size: 16),
                  label: const Text('View Reason'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.greyDark,
                  ),
                ),
              ]
              // expired → Re-apply
              else if (status == ApplicationStatus.expired) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => context.pushNamed(
                      RouteNames.clubApply,
                      pathParameters: {'id': widget.app.clubId},
                    ),
                    child: const Text('Re-apply'),
                  ),
                ),
              ],
            ] else ...[
              const SizedBox(height: 12),
              const Center(
                child: SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.brand,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _statusColor(ApplicationStatus status) => switch (status) {
    ApplicationStatus.pending => AppColors.warning,
    ApplicationStatus.approvedPendingStudent => AppColors.info,
    ApplicationStatus.accepted => AppColors.success,
    ApplicationStatus.rejectedByLeader => AppColors.danger,
    ApplicationStatus.rejectedByStudent => AppColors.greyDark,
    ApplicationStatus.expired => AppColors.greyDark,
  };
}
