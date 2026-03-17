/// Event Approval Screen — FR 3.2.
///
/// Live queue of pending events pulled directly from Supabase.
/// Each card displays full event metadata, club name, and conflict status.
/// Approving or rejecting a card immediately invalidates the provider so
/// the queue updates without a manual refresh (optimistic removal).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../event_management/providers/event_providers.dart';
import '../widgets/pending_event_card.dart';

/// Admin screen for adjudicating pending event proposals.
class EventApprovalScreen extends ConsumerStatefulWidget {
  const EventApprovalScreen({super.key});

  @override
  ConsumerState<EventApprovalScreen> createState() =>
      _EventApprovalScreenState();
}

class _EventApprovalScreenState extends ConsumerState<EventApprovalScreen> {
  /// IDs currently processing an action — disables their card buttons.
  final Set<String> _processingIds = {};

  // ============================================================
  // Approve
  // ============================================================

  Future<void> _handleApprove(String eventId, String? eventTitle) async {
    setState(() => _processingIds.add(eventId));
    try {
      await ref.read(approveEventProvider)(
        eventId,
        eventTitle: eventTitle,
      );
      _showSnack('Event approved successfully.', isSuccess: true);
    } catch (e) {
      _showSnack('Failed to approve: $e', isSuccess: false);
    } finally {
      if (mounted) setState(() => _processingIds.remove(eventId));
    }
  }

  // ============================================================
  // Reject (shows dialog to collect reason)
  // ============================================================

  Future<void> _handleReject(String eventId, String? eventTitle) async {
    final reason = await _showRejectionDialog(eventTitle ?? 'this event');
    if (reason == null) return; // User cancelled

    setState(() => _processingIds.add(eventId));
    try {
      await ref.read(rejectEventProvider)(
        eventId,
        reason,
        eventTitle: eventTitle,
      );
      _showSnack('Event rejected.', isSuccess: false);
    } catch (e) {
      _showSnack('Failed to reject: $e', isSuccess: false);
    } finally {
      if (mounted) setState(() => _processingIds.remove(eventId));
    }
  }

  // ============================================================
  // Rejection dialog
  // ============================================================

  Future<String?> _showRejectionDialog(String eventTitle) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.block_rounded,
                color: AppColors.danger,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Reject Event',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.black.withValues(alpha: 0.6),
                    height: 1.5,
                  ),
                  children: [
                    const TextSpan(text: 'You are rejecting '),
                    TextSpan(
                      text: '"$eventTitle"',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const TextSpan(
                      text:
                          '. Please provide a reason so the club organizer'
                          ' can address the issue.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                autofocus: true,
                maxLines: 3,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  labelText: 'Reason for rejection',
                  hintText: 'e.g. Venue is unavailable for this date...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'A reason is required.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actionsPadding:
            const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, controller.text.trim());
              }
            },
            child: const Text('Confirm Rejection'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Snack helper
  // ============================================================

  void _showSnack(String message, {required bool isSuccess}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isSuccess ? AppColors.success : AppColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  // ============================================================
  // Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final asyncEvents = ref.watch(pendingEventsWithConflictsProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(pendingEventsWithConflictsProvider);
          await ref.read(pendingEventsWithConflictsProvider.future);
        },
        child: asyncEvents.when(
          loading: _buildLoading,
          error: _buildError,
          data: _buildContent,
        ),
      ),
    );
  }

  // ── Loading state ──────────────────────────────────────────────
  Widget _buildLoading() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  // ── Error state ────────────────────────────────────────────────
  Widget _buildError(Object error, StackTrace _) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 52,
              color: AppColors.danger.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load events',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () =>
                  ref.invalidate(pendingEventsWithConflictsProvider),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // ── Data state ─────────────────────────────────────────────────
  Widget _buildContent(List<dynamic> events) {
    // Derive conflict-risk IDs from the provider (pure Dart, no extra query).
    final riskIds = ref.watch(pendingConflictRiskIdsProvider);

    if (events.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.playlist_add_check_rounded,
                        size: 38,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Queue Clear',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No pending events require review.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.greyDark,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Approved-vs-pending conflicts (red banner inside card).
    final approvedConflictCount =
        events.where((e) => e.hasConflict as bool).length;
    // Pending-vs-pending conflicts (amber border on card).
    final riskCount = events
        .where((e) => riskIds.contains(e.event.id as String))
        .length;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // ── Page header ──────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Event Approval',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(width: 10),
                    // Count badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${events.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                // Show the most severe signal first.
                Text(
                  approvedConflictCount > 0
                      ? '$approvedConflictCount venue conflict${approvedConflictCount == 1 ? '' : 's'} with approved events'
                      : riskCount > 0
                          ? '$riskCount event${riskCount == 1 ? '' : 's'} competing for the same venue slot'
                          : 'All events are conflict-free',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: approvedConflictCount > 0
                            ? AppColors.danger
                            : riskCount > 0
                                ? const Color(0xFFB45309) // amber-700
                                : AppColors.greyDark,
                        fontWeight: (approvedConflictCount > 0 || riskCount > 0)
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                ),
              ],
            ),
          ),
        ),

        // ── Event list ────────────────────────────────────
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          sliver: SliverList.builder(
            itemCount: events.length,
            itemBuilder: (context, index) {
              final item = events[index];
              final event = item.event;
              final eventId = event.id as String;
              return PendingEventCard(
                eventWithConflict: item,
                isLoading: _processingIds.contains(eventId),
                isConflictRisk: riskIds.contains(eventId),
                onApprove: () => _handleApprove(
                  eventId,
                  event.title as String?,
                ),
                onReject: () => _handleReject(
                  eventId,
                  event.title as String?,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
