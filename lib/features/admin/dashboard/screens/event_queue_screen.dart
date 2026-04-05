/// Event Queue Screen.
///
/// Admin approval queue for pending events.
/// Displays each event with conflict detection results from the ConflictEngine.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/audit_service.dart';
import '../../../admin/event_management/providers/event_providers.dart';
import '../../../admin/event_management/services/event_management_service.dart';
import '../widgets/event_card.dart';

/// Event approval queue screen.
///
/// Consumes [pendingEventsWithConflictsProvider] to display events enriched
/// with conflict data. The screen does not know how conflicts are calculated —
/// it only renders the results from the logic tier.
class EventQueueScreen extends ConsumerStatefulWidget {
  const EventQueueScreen({super.key});

  @override
  ConsumerState<EventQueueScreen> createState() => _EventQueueScreenState();
}

class _EventQueueScreenState extends ConsumerState<EventQueueScreen> {
  /// Tracks which event IDs are currently processing an action.
  final Set<String> _processingIds = {};

  Future<void> _handleAction(String eventId, String newStatus) async {
    setState(() => _processingIds.add(eventId));

    try {
      if (newStatus == 'approved') {
        await EventManagementService.instance.approveEvent(eventId);
      } else {
        await EventManagementService.instance.rejectEvent(
          eventId,
          'Rejected by admin from Event Queue.',
        );
      }
      ref.invalidate(pendingEventsProvider);
      ref.invalidate(approvedEventsProvider);
      ref.invalidate(pendingEventsWithConflictsProvider);

      // FR 1.3 — Audit Trail (fire-and-forget)
      AuditService.instance.logAction(
        action: newStatus == 'approved'
            ? 'EVENT_APPROVAL'
            : 'EVENT_REJECTION',
        entity: 'event',
        description: 'Event $newStatus',
        metadata: {'event_id': eventId, 'new_status': newStatus},
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newStatus == 'approved'
                  ? 'Event approved successfully'
                  : 'Event rejected',
            ),
            backgroundColor: newStatus == 'approved'
                ? AppColors.success
                : AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update event: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _processingIds.remove(eventId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncEvents = ref.watch(pendingEventsWithConflictsProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(pendingEventsWithConflictsProvider);
          // Wait for the new data to arrive
          await ref.read(pendingEventsWithConflictsProvider.future);
        },
        child: asyncEvents.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 48,
                    color: AppColors.danger,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Failed to load events',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () =>
                        ref.invalidate(pendingEventsWithConflictsProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (events) {
            if (events.isEmpty) {
              return LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.event_available_rounded,
                              size: 56,
                              color: AppColors.success.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'All Caught Up!',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No pending events to review.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            // Count conflicts for the header
            final conflictCount = events.where((e) => e.hasConflict).length;

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // ── Header ──────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Event Approvals',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.0,
                                color: AppColors.black,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.brand.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${events.length} pending',
                                style: const TextStyle(
                                  color: AppColors.brandDark,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (conflictCount > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.danger.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '$conflictCount conflict${conflictCount == 1 ? '' : 's'}',
                                  style: const TextStyle(
                                    color: AppColors.danger,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                            const Spacer(),
                            Text(
                              'Last updated: ${DateFormat('HH:mm').format(DateTime.now())}',
                              style: TextStyle(
                                color: AppColors.black.withValues(alpha: 0.4),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Event List ──────────────────────────
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  sliver: SliverList.builder(
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final item = events[index];
                      return EventCard(
                        eventWithConflict: item,
                        isLoading: _processingIds.contains(item.event.id),
                        onApprove: () =>
                            _handleAction(item.event.id, 'approved'),
                        onReject: () =>
                            _handleAction(item.event.id, 'rejected'),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
