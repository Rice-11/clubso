/// Event Queue Screen.
///
/// Admin approval queue for pending events.
/// Displays each event with conflict detection results from the ConflictEngine.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../admin/event_management/providers/event_providers.dart';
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
      final updateStatus = ref.read(updateEventStatusProvider);
      await updateStatus(eventId, newStatus);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newStatus == 'approved'
                  ? 'Event approved successfully'
                  : 'Event rejected',
            ),
            backgroundColor: newStatus == 'approved'
                ? Colors.green[700]
                : Colors.red[700],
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
            backgroundColor: Colors.red[700],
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
                    color: Colors.red[300],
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
                              color: Colors.green[200],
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
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Event Queue',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${events.length} pending event${events.length == 1 ? '' : 's'}'
                          '${conflictCount > 0 ? ' · $conflictCount conflict${conflictCount == 1 ? '' : 's'}' : ''}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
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
