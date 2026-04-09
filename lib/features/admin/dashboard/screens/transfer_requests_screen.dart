/// Admin screen for reviewing leadership transfer requests.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/leadership_transfer_request_model.dart';
import '../providers/leadership_transfer_request_providers.dart';

class TransferRequestsScreen extends ConsumerWidget {
  const TransferRequestsScreen({super.key});

  static const _kDateFormat = 'dd MMM yyyy, hh:mm a';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(leadershipTransferRequestsProvider);
    final processingIds = ref.watch(leadershipTransferProcessingIdsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.swap_horiz_rounded,
                  size: 18,
                  color: AppColors.info,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transfer Requests',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Approve or reject pending leadership handovers',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () =>
                    ref.invalidate(leadershipTransferRequestsProvider),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Refresh'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: colorScheme.outlineVariant),
          const SizedBox(height: 16),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: requestsAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  ),
                  error: (error, _) => _TransferErrorState(
                    message: 'Failed to load transfer requests.\n$error',
                    onRetry: () =>
                        ref.invalidate(leadershipTransferRequestsProvider),
                  ),
                  data: (requests) {
                    if (requests.isEmpty) {
                      return const _TransferEmptyState();
                    }

                    return ListView.separated(
                      itemCount: requests.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, index) {
                        final request = requests[index];
                        final isProcessing = processingIds.contains(request.id);

                        return _TransferRequestCard(
                          request: request,
                          requestedAtLabel: DateFormat(
                            _kDateFormat,
                          ).format(request.requestedAt),
                          isProcessing: isProcessing,
                          onApprove: isProcessing
                              ? null
                              : () => _handleApprove(context, ref, request),
                          onReject: isProcessing
                              ? null
                              : () => _handleReject(context, ref, request),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleApprove(
    BuildContext context,
    WidgetRef ref,
    LeadershipTransferRequestModel request,
  ) async {
    final confirmed = await _showDecisionDialog(
      context,
      title: 'Approve transfer request?',
      description:
          'Approve leadership transfer for ${request.clubName} from '
          '${request.fromProfileName} to ${request.toProfileName}.',
      confirmLabel: 'Approve',
      accentColor: AppColors.success,
    );
    if (confirmed != true || !context.mounted) return;

    _setProcessing(ref, request.id, true);
    try {
      await ref.read(approveLeadershipTransferRequestProvider)(request);
      if (!context.mounted) return;
      AppToast.showSuccess(
        context,
        'Leadership transfer approved for ${request.clubName}.',
      );
    } catch (e) {
      if (!context.mounted) return;
      AppToast.showError(context, 'Approval failed: $e');
    } finally {
      _setProcessing(ref, request.id, false);
    }
  }

  Future<void> _handleReject(
    BuildContext context,
    WidgetRef ref,
    LeadershipTransferRequestModel request,
  ) async {
    final confirmed = await _showDecisionDialog(
      context,
      title: 'Reject transfer request?',
      description:
          'Reject leadership transfer for ${request.clubName} from '
          '${request.fromProfileName} to ${request.toProfileName}.',
      confirmLabel: 'Reject',
      accentColor: AppColors.danger,
    );
    if (confirmed != true || !context.mounted) return;

    _setProcessing(ref, request.id, true);
    try {
      await ref.read(rejectLeadershipTransferRequestProvider)(request);
      if (!context.mounted) return;
      AppToast.showInfo(
        context,
        'Leadership transfer request rejected for ${request.clubName}.',
      );
    } catch (e) {
      if (!context.mounted) return;
      AppToast.showError(context, 'Rejection failed: $e');
    } finally {
      _setProcessing(ref, request.id, false);
    }
  }

  Future<bool?> _showDecisionDialog(
    BuildContext context, {
    required String title,
    required String description,
    required String confirmLabel,
    required Color accentColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: AppColors.white,
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  void _setProcessing(WidgetRef ref, String requestId, bool isProcessing) {
    ref
        .read(leadershipTransferProcessingIdsProvider.notifier)
        .setProcessing(requestId, isProcessing);
  }
}

class _TransferRequestCard extends StatelessWidget {
  const _TransferRequestCard({
    required this.request,
    required this.requestedAtLabel,
    required this.isProcessing,
    required this.onApprove,
    required this.onReject,
  });

  final LeadershipTransferRequestModel request;
  final String requestedAtLabel;
  final bool isProcessing;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    request.clubName,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    'Pending',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 1, color: cs.outlineVariant),

          // ── Transfer info ────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              children: [
                // From → To row
                Row(
                  children: [
                    Expanded(
                      child: _ProfileCell(
                        label: 'Current President',
                        name: request.fromProfileName,
                        email: request.fromProfileEmail,
                        cs: cs,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    Expanded(
                      child: _ProfileCell(
                        label: 'Incoming President',
                        name: request.toProfileName,
                        email: request.toProfileEmail,
                        cs: cs,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Timestamp row
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      requestedAtLabel,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Divider(height: 1, color: cs.outlineVariant),

          // ── Actions ──────────────────────────────────────────────
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    label: isProcessing ? 'Processing…' : 'Reject',
                    onPressed: onReject,
                    foregroundColor: AppColors.danger,
                    backgroundColor: AppColors.danger.withValues(alpha: 0.05),
                    borderColor: Colors.transparent,
                  ),
                ),
                VerticalDivider(width: 1, color: cs.outlineVariant),
                Expanded(
                  child: _ActionButton(
                    label: isProcessing ? 'Processing…' : 'Approve',
                    onPressed: onApprove,
                    foregroundColor: AppColors.success,
                    backgroundColor: AppColors.success.withValues(alpha: 0.05),
                    borderColor: Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileCell extends StatelessWidget {
  const _ProfileCell({
    required this.label,
    required this.name,
    required this.email,
    required this.cs,
  });

  final String label;
  final String name;
  final String? email;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: cs.onSurfaceVariant,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          name,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: cs.onSurface,
          ),
        ),
        if (email != null && email!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            email!,
            style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.onPressed,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color foregroundColor;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: foregroundColor,
        backgroundColor: backgroundColor,
        padding: const EdgeInsets.symmetric(vertical: 18),
        shape: const RoundedRectangleBorder(),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Text(label),
    );
  }
}


class _TransferEmptyState extends StatelessWidget {
  const _TransferEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 42,
            color: AppColors.success.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 10),
          Text(
            'No pending transfer requests',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'New requests will appear here for management review.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransferErrorState extends StatelessWidget {
  const _TransferErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.danger),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
            ),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
