library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/event_registration_model.dart';
import '../providers/providers.dart';
import '../repositories/event_repository.dart';

class EventRegistrationsScreen extends ConsumerWidget {
  const EventRegistrationsScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final regsAsync = ref.watch(eventRegistrationsProvider(eventId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Registrations')),
      body: regsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (e, _) => Center(
          child: Text(
            'Failed to load registrations',
            style: theme.textTheme.bodyLarge,
          ),
        ),
        data: (regs) {
          final disputes = regs
              .where((r) => r.isDisputePending)
              .toList();
          final resolvedDisputes = regs
              .where((r) => r.isDisputeResolved)
              .toList();
          final registered = regs
              .where((r) => r.status == RegistrationStatus.registered)
              .toList();
          final attended = regs
              .where((r) => r.status == RegistrationStatus.attended)
              .toList();
          final waitlisted = regs
              .where((r) => r.status == RegistrationStatus.waitlisted)
              .toList();

          if (regs.isEmpty) {
            return Center(
              child: Text(
                'No registrations yet.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
            );
          }

          return ListView(
            children: [
              // ── Disputes (always first so leaders see them immediately) ──
              if (disputes.isNotEmpty) ...[
                _DisputeSectionHeader(count: disputes.length),
                ...disputes.map((r) => _DisputeTile(reg: r, eventId: eventId)),
                const Divider(height: 24),
              ],

              // ── Resolved disputes (collapsed, read-only) ──
              if (resolvedDisputes.isNotEmpty)
                _ResolvedDisputesSection(disputes: resolvedDisputes),

              if (registered.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Registered',
                  count: registered.length,
                ),
                ...registered.map((r) => _RegTile(reg: r)),
              ],
              if (attended.isNotEmpty) ...[
                _SectionHeader(title: 'Attended', count: attended.length),
                ...attended.map((r) => _RegTile(reg: r)),
              ],
              if (waitlisted.isNotEmpty) ...[
                _SectionHeader(title: 'Waitlist', count: waitlisted.length),
                ...waitlisted.map((r) => _RegTile(reg: r)),
              ],
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────
// Dispute section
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

class _DisputeTile extends ConsumerStatefulWidget {
  const _DisputeTile({required this.reg, required this.eventId});

  final EventRegistrationModel reg;
  final String eventId;

  @override
  ConsumerState<_DisputeTile> createState() => _DisputeTileState();
}

class _DisputeTileState extends ConsumerState<_DisputeTile> {
  bool _isDeletingPhotos = false;
  bool _isDismissing = false;

  bool get _isBusy => _isDeletingPhotos || _isDismissing;

  /// Deletes all of the student's Moments photos, then resolves the dispute.
  Future<void> _deleteAllPhotosAndResolve() async {
    final name = widget.reg.studentName ?? 'this student';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete photos & resolve?'),
        content: Text(
          'This will permanently delete every photo $name uploaded '
          'to this event\'s Moments album, then mark the dispute as resolved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete & Resolve'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeletingPhotos = true);
    try {
      final count = await EventRepository.instance.deleteUserMomentsForEvent(
        eventId: widget.eventId,
        uploadedById: widget.reg.profileId,
      );
      await EventRepository.instance.resolveDispute(
        registrationId: widget.reg.id,
      );
      if (mounted) {
        ref.invalidate(momentBucketProvider(widget.eventId));
        ref.invalidate(eventRegistrationsProvider(widget.eventId));
        AppToast.showSuccess(
          context,
          count == 0
              ? 'Dispute resolved (no photos to remove).'
              : '$count photo${count == 1 ? '' : 's'} removed, dispute resolved.',
        );
      }
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Action failed.');
    } finally {
      if (mounted) setState(() => _isDeletingPhotos = false);
    }
  }

  /// Resolves the dispute without touching any photos.
  Future<void> _dismissDispute() async {
    final name = widget.reg.studentName ?? 'this student';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Dismiss dispute?'),
        content: Text('Mark $name\'s dispute as reviewed without deleting their photos.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDismissing = true);
    try {
      await EventRepository.instance.resolveDispute(
        registrationId: widget.reg.id,
      );
      if (mounted) {
        ref.invalidate(eventRegistrationsProvider(widget.eventId));
        AppToast.showSuccess(context, 'Dispute dismissed.');
      }
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Failed to dismiss dispute.');
    } finally {
      if (mounted) setState(() => _isDismissing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reg = widget.reg;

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
              backgroundImage: reg.studentAvatarUrl != null
                  ? CachedNetworkImageProvider(reg.studentAvatarUrl!)
                  : null,
              child: reg.studentAvatarUrl == null
                  ? Text(
                      (reg.studentName?.isNotEmpty == true)
                          ? reg.studentName![0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.warning,
                        fontSize: 12,
                      ),
                    )
                  : null,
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
                          reg.studentName ?? 'Student',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.flag,
                        color: AppColors.warning,
                        size: 16,
                      ),
                    ],
                  ),
                  Text(
                    reg.studentId ?? reg.studentEmail ?? '',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                  if (reg.disputeReason != null &&
                      reg.disputeReason!.isNotEmpty) ...[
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
                  if (reg.disputedAt != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Filed ${DateFormat('d MMM, HH:mm').format(reg.disputedAt!.toLocal())}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                        fontSize: 10,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  // ── Leader actions ─────────────────────────────────
                  Row(
                    children: [
                      // Dismiss (no photo deletion)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isBusy ? null : _dismissDispute,
                          icon: _isDismissing
                              ? const SizedBox(
                                  height: 14,
                                  width: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.greyDark,
                                  ),
                                )
                              : const Icon(
                                  Icons.check_circle_outline,
                                  size: 16,
                                ),
                          label: Text(
                            _isDismissing ? 'Dismissing…' : 'Dismiss',
                          ),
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
                      // Delete photos + resolve
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              _isBusy ? null : _deleteAllPhotosAndResolve,
                          icon: _isDeletingPhotos
                              ? const SizedBox(
                                  height: 14,
                                  width: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.danger,
                                  ),
                                )
                              : const Icon(
                                  Icons.delete_sweep_outlined,
                                  size: 16,
                                ),
                          label: Text(
                            _isDeletingPhotos
                                ? 'Removing…'
                                : 'Delete & Resolve',
                          ),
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
// Standard registration rows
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

class _RegTile extends StatelessWidget {
  const _RegTile({required this.reg});

  final EventRegistrationModel reg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.brandLight,
        backgroundImage: reg.studentAvatarUrl != null
            ? CachedNetworkImageProvider(reg.studentAvatarUrl!)
            : null,
        child: reg.studentAvatarUrl == null
            ? Text(
                (reg.studentName?.isNotEmpty == true)
                    ? reg.studentName![0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.brand,
                  fontSize: 12,
                ),
              )
            : null,
      ),
      title: Text(reg.studentName ?? 'Student', style: theme.textTheme.bodyMedium),
      subtitle: Text(
        reg.studentId ?? reg.studentEmail ?? '',
        style: theme.textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (reg.isDisputePending)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Icon(Icons.flag, color: AppColors.warning, size: 16),
            ),
          if (reg.hasCheckedIn)
            const Icon(
              Icons.check_circle,
              color: AppColors.success,
              size: 20,
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Resolved disputes section
// ─────────────────────────────────────────

class _ResolvedDisputesSection extends StatelessWidget {
  const _ResolvedDisputesSection({required this.disputes});

  final List<EventRegistrationModel> disputes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: const Icon(
        Icons.flag_outlined,
        size: 18,
        color: AppColors.greyDark,
      ),
      title: Text(
        'Resolved Disputes (${disputes.length})',
        style: theme.textTheme.labelLarge?.copyWith(
          color: AppColors.greyDark,
          fontWeight: FontWeight.bold,
        ),
      ),
      // Collapsed by default — leaders only open when they want to review history.
      initiallyExpanded: false,
      children: disputes.map((r) => _ResolvedDisputeTile(reg: r)).toList(),
    );
  }
}

class _ResolvedDisputeTile extends StatelessWidget {
  const _ResolvedDisputeTile({required this.reg});

  final EventRegistrationModel reg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.grey.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.grey.withValues(alpha: 0.15),
              backgroundImage: reg.studentAvatarUrl != null
                  ? CachedNetworkImageProvider(reg.studentAvatarUrl!)
                  : null,
              child: reg.studentAvatarUrl == null
                  ? Text(
                      (reg.studentName?.isNotEmpty == true)
                          ? reg.studentName![0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.greyDark,
                        fontSize: 12,
                      ),
                    )
                  : null,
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
                          reg.studentName ?? 'Student',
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
                    reg.studentId ?? reg.studentEmail ?? '',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                  if (reg.disputeReason != null &&
                      reg.disputeReason!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '"${reg.disputeReason}"',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                        fontStyle: FontStyle.italic,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (reg.disputeResolvedAt != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Resolved ${DateFormat('d MMM, HH:mm').format(reg.disputeResolvedAt!.toLocal())}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.success,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
