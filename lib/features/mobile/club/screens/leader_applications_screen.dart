library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/club_application_model.dart';
import '../providers/providers.dart';

class LeaderApplicationsScreen extends ConsumerStatefulWidget {
  const LeaderApplicationsScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<LeaderApplicationsScreen> createState() =>
      _LeaderApplicationsScreenState();
}

class _LeaderApplicationsScreenState
    extends ConsumerState<LeaderApplicationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(leaderApplicationsProvider.notifier).load(widget.clubId);
    });
  }

  // Dialogs live here so they use the screen's stable ConsumerStatefulWidget
  // context — avoids the _dependents.isEmpty assertion that fires when the
  // card's ListView item context is used (MediaQuery dependent gets deactivated
  // temporarily when the keyboard appears during autofocus).

  Future<void> _handleApprove(String appId, String? applicantName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Approve Application'),
        content: Text(
          'Approve ${applicantName ?? "this applicant"}\'s application? '
          'They will be notified and have 7 days to accept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final ok = await ref
          .read(leaderApplicationsProvider.notifier)
          .approve(appId);
      if (!ok && mounted) {
        AppToast.showError(
          context,
          ref.read(leaderApplicationsProvider).errorMessage ??
              'Failed to approve',
        );
      }
    }
  }

  Future<void> _handleReject(String appId) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reject Application'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Rejection Reason',
            hintText: 'Required — student will see this',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              Navigator.of(dialogContext).pop(text);
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (reason != null && reason.isNotEmpty && mounted) {
      final ok = await ref
          .read(leaderApplicationsProvider.notifier)
          .reject(appId, reason: reason);
      if (!ok && mounted) {
        AppToast.showError(
          context,
          ref.read(leaderApplicationsProvider).errorMessage ??
              'Failed to reject',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(leaderApplicationsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Applications')),
      body: state.isLoading && state.applications.isEmpty
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            )
          : state.errorMessage != null && state.applications.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 64,
                    color: AppColors.danger,
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      state.errorMessage!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.greyDark,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => ref
                        .read(leaderApplicationsProvider.notifier)
                        .load(widget.clubId),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      foregroundColor: AppColors.black,
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : state.applications.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.people_outline,
                    size: 64,
                    color: AppColors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No pending applications',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => ref
                  .read(leaderApplicationsProvider.notifier)
                  .load(widget.clubId),
              color: AppColors.brand,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: state.applications.length,
                itemBuilder: (_, i) {
                  final app = state.applications[i];
                  return _ApplicationReviewCard(
                    app: app,
                    onApprovePressed: () =>
                        _handleApprove(app.id, app.applicantName),
                    onRejectPressed: () => _handleReject(app.id),
                  );
                },
              ),
            ),
    );
  }
}

class _ApplicationReviewCard extends StatelessWidget {
  const _ApplicationReviewCard({
    required this.app,
    required this.onApprovePressed,
    required this.onRejectPressed,
  });

  final ClubApplicationModel app;
  final VoidCallback onApprovePressed;
  final VoidCallback onRejectPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.brandLight,
                  backgroundImage: app.applicantAvatarUrl != null
                      ? CachedNetworkImageProvider(app.applicantAvatarUrl!)
                      : null,
                  child: app.applicantAvatarUrl == null
                      ? Text(
                          (app.applicantName?.isNotEmpty == true)
                              ? app.applicantName![0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.brand,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.applicantName ?? 'Applicant',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Applied ${DateFormat('d MMM yyyy').format(app.appliedAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (app.reason.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.brandLight.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(app.reason, style: theme.textTheme.bodySmall),
              ),
            ],
            if (app.skillTags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: app.skillTags.map((s) {
                  return Chip(
                    label: Text(s, style: const TextStyle(fontSize: 11)),
                    padding: EdgeInsets.zero,
                    side: BorderSide.none,
                    backgroundColor: AppColors.brandLight,
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onRejectPressed,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: onApprovePressed,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      foregroundColor: AppColors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
