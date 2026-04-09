/// Event Management Screen — FR 3.2.
///
/// Top-level tab container with two views:
///   • Pending Queue  — live queue of events awaiting adjudication.
///   • Approved Events — all approved events with admin cancellation.
///
/// Approving or rejecting a card immediately invalidates the provider so
/// the queue updates without a manual refresh (optimistic removal).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/event_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../event_management/providers/event_providers.dart';
import '../widgets/pending_event_card.dart';

// ── Sort & filter state (Pending Queue) ──────────────────────────────────────

enum _EventSortOrder {
  oldestFirst('Oldest First'),
  newestFirst('Newest First'),
  conflictsFirst('Conflicts First');

  const _EventSortOrder(this.label);
  final String label;
}

enum _EventFilter { all, hasConflict, risk }

// ═════════════════════════════════════════════════════════════════════════════
// Root screen — tab shell
// ═════════════════════════════════════════════════════════════════════════════

class EventApprovalScreen extends StatelessWidget {
  const EventApprovalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 2,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.event_note_rounded,
                  size: 28,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Text(
                  'Event Management',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                // Segmented tab bar aligned to the right
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    dividerHeight: 0,
                    indicator: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    labelColor: theme.colorScheme.primary,
                    unselectedLabelColor: theme.colorScheme.onSurface
                        .withValues(alpha: 0.55),
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    tabs: const [
                      Tab(text: 'Pending Queue'),
                      Tab(text: 'Approved Events'),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // ── Tab content ───────────────────────────
            const Expanded(
              child: TabBarView(
                children: [_PendingQueueTab(), _ApprovedEventsTab()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Tab 1 — Pending Queue (original EventApprovalScreen logic, header removed)
// ═════════════════════════════════════════════════════════════════════════════

class _PendingQueueTab extends ConsumerStatefulWidget {
  const _PendingQueueTab();

  @override
  ConsumerState<_PendingQueueTab> createState() => _PendingQueueTabState();
}

class _PendingQueueTabState extends ConsumerState<_PendingQueueTab> {
  final Set<String> _processingIds = {};

  _EventSortOrder _sortOrder = _EventSortOrder.oldestFirst;
  _EventFilter _filterMode = _EventFilter.all;

  // ── Approve ────────────────────────────────────────────────────

  Future<void> _handleApprove(String eventId, String? eventTitle) async {
    setState(() => _processingIds.add(eventId));
    try {
      await ref.read(approveEventProvider)(eventId, eventTitle: eventTitle);
      _showSnack('Event approved successfully.', isSuccess: true);
    } catch (e) {
      _showSnack('Failed to approve: $e', isSuccess: false);
    } finally {
      if (mounted) setState(() => _processingIds.remove(eventId));
    }
  }

  // ── Reject ─────────────────────────────────────────────────────

  Future<void> _handleReject(String eventId, String? eventTitle) async {
    final reason = await _showRejectionDialog(eventTitle ?? 'this event');
    if (reason == null) return;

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

  // ── Rejection dialog ───────────────────────────────────────────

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
                    borderRadius: BorderRadius.circular(14),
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
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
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
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(ctx, controller.text.trim());
              }
            },
            child: const Text('Confirm Rejection'),
          ),
        ],
      ),
    );
  }

  // ── Snack helper ───────────────────────────────────────────────

  void _showSnack(String message, {required bool isSuccess}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? AppColors.success : AppColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final asyncEvents = ref.watch(pendingEventsWithConflictsProvider);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sub-header: pending count badge + refresh
        Row(
          children: [
            asyncEvents.whenOrNull(
                  data: (events) => events.isEmpty
                      ? const SizedBox.shrink()
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${events.length} pending',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.warning,
                            ),
                          ),
                        ),
                ) ??
                const SizedBox.shrink(),
            const Spacer(),
            FilledButton.tonalIcon(
              onPressed: () =>
                  ref.invalidate(pendingEventsWithConflictsProvider),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Refresh'),
            ),
          ],
        ),

        const SizedBox(height: 6),

        // Subtitle / conflict signal
        asyncEvents.whenOrNull(
              data: (events) {
                if (events.isEmpty) return const SizedBox.shrink();
                final riskIds = ref.watch(pendingConflictRiskIdsProvider);
                final approvedConflictCount = events
                    .where((e) => e.hasConflict)
                    .length;
                final riskCount = events
                    .where((e) => riskIds.contains(e.event.id))
                    .length;
                return Text(
                  approvedConflictCount > 0
                      ? '$approvedConflictCount venue conflict${approvedConflictCount == 1 ? '' : 's'} with approved events'
                      : riskCount > 0
                      ? '$riskCount event${riskCount == 1 ? '' : 's'} competing for the same venue slot'
                      : 'All events are conflict-free',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: approvedConflictCount > 0
                        ? AppColors.danger
                        : riskCount > 0
                        ? AppColors.warning
                        : AppColors.greyDark,
                    fontWeight: (approvedConflictCount > 0 || riskCount > 0)
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                );
              },
            ) ??
            const SizedBox.shrink(),

        const SizedBox(height: 10),

        // Filter / Sort toolbar
        _buildToolbar(context),
        const SizedBox(height: 12),

        // Content
        Expanded(
          child: asyncEvents.when(
            loading: _buildLoading,
            error: _buildError,
            data: _buildContent,
          ),
        ),
      ],
    );
  }

  // ── Filter / Sort toolbar ──────────────────────────────────────

  Widget _buildToolbar(BuildContext context) {
    final theme = Theme.of(context);

    Widget filterChip(_EventFilter mode, String label, Color color) {
      final selected = _filterMode == mode;
      return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: FilterChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => setState(() => _filterMode = mode),
          selectedColor: color.withValues(alpha: 0.15),
          checkmarkColor: color,
          labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected
                ? color
                : theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
          side: BorderSide(
            color: selected
                ? color.withValues(alpha: 0.45)
                : theme.colorScheme.outline.withValues(alpha: 0.2),
          ),
          backgroundColor: theme.colorScheme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
      );
    }

    return Row(
      children: [
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<_EventSortOrder>(
              value: _sortOrder,
              isDense: true,
              icon: const Icon(Icons.unfold_more_rounded, size: 16),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
              onChanged: (v) {
                if (v != null) setState(() => _sortOrder = v);
              },
              items: _EventSortOrder.values
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                  .toList(),
            ),
          ),
        ),
        const SizedBox(width: 12),
        filterChip(_EventFilter.all, 'All', AppColors.greyDark),
        filterChip(_EventFilter.hasConflict, 'Has Conflict', AppColors.danger),
        filterChip(_EventFilter.risk, 'Conflict Risk', AppColors.warning),
      ],
    );
  }

  // ── Loading state ──────────────────────────────────────────────

  Widget _buildLoading() => const Center(child: CircularProgressIndicator());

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
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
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

  Widget _buildContent(List<dynamic> rawEvents) {
    final riskIds = ref.watch(pendingConflictRiskIdsProvider);

    var events = rawEvents.where((e) {
      return switch (_filterMode) {
        _EventFilter.all => true,
        _EventFilter.hasConflict => (e.hasConflict as bool),
        _EventFilter.risk => riskIds.contains(e.event.id as String),
      };
    }).toList();

    events.sort((a, b) {
      return switch (_sortOrder) {
        _EventSortOrder.oldestFirst =>
          (a.event.startTime as DateTime).compareTo(
            b.event.startTime as DateTime,
          ),
        _EventSortOrder.newestFirst =>
          (b.event.startTime as DateTime).compareTo(
            a.event.startTime as DateTime,
          ),
        _EventSortOrder.conflictsFirst =>
          (b.hasConflict as bool ? 1 : 0).compareTo(
            a.hasConflict as bool ? 1 : 0,
          ),
      };
    });

    if (rawEvents.isEmpty) {
      return Center(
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
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'No pending events require review.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.greyDark),
            ),
          ],
        ),
      );
    }

    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: events.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.filter_list_off_rounded,
                      size: 48,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No events match this filter',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: events.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = events[index];
                  final event = item.event;
                  final eventId = event.id as String;
                  return PendingEventCard(
                    eventWithConflict: item,
                    isLoading: _processingIds.contains(eventId),
                    isConflictRisk: riskIds.contains(eventId),
                    onApprove: () =>
                        _handleApprove(eventId, event.title as String?),
                    onReject: () =>
                        _handleReject(eventId, event.title as String?),
                  );
                },
              ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Tab 2 — Approved Events
// ═════════════════════════════════════════════════════════════════════════════

class _ApprovedEventsTab extends ConsumerStatefulWidget {
  const _ApprovedEventsTab();

  @override
  ConsumerState<_ApprovedEventsTab> createState() => _ApprovedEventsTabState();
}

class _ApprovedEventsTabState extends ConsumerState<_ApprovedEventsTab> {
  final Set<String> _processingIds = {};

  // ── Cancel ─────────────────────────────────────────────────────

  Future<void> _handleCancel(String eventId, String eventTitle) async {
    final confirmed = await _showCancelDialog(eventTitle);
    if (confirmed != true) return;

    setState(() => _processingIds.add(eventId));
    try {
      await ref.read(cancelEventProvider)(eventId, eventTitle: eventTitle);
      _showSnack('Event "$eventTitle" has been cancelled.');
    } catch (e) {
      _showSnack('Failed to cancel event: $e', isError: true);
    } finally {
      if (mounted) setState(() => _processingIds.remove(eventId));
    }
  }

  Future<bool?> _showCancelDialog(String eventTitle) {
    return showDialog<bool>(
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
                Icons.cancel_rounded,
                color: AppColors.danger,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Cancel Event',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: 13,
              color: AppColors.black.withValues(alpha: 0.65),
              height: 1.5,
            ),
            children: [
              const TextSpan(text: 'You are about to cancel '),
              TextSpan(
                text: '"$eventTitle"',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const TextSpan(
                text:
                    '. This will update the event status to cancelled and'
                    ' notify registered attendees. This action cannot be undone.',
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Event'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Event'),
          ),
        ],
      ),
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : AppColors.greyDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final asyncEvents = ref.watch(approvedEventsProvider);

    return asyncEvents.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _buildError(e),
      data: _buildContent,
    );
  }

  Widget _buildError(Object error) {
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
              'Failed to load approved events',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => ref.invalidate(approvedEventsProvider),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(List<EventModel> events) {
    if (events.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.info.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.event_available_rounded,
                size: 38,
                color: AppColors.info.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No Approved Events',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Events you approve will appear here.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.greyDark),
            ),
          ],
        ),
      );
    }

    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: events.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final event = events[index];
            return _ApprovedEventCard(
              event: event,
              isLoading: _processingIds.contains(event.id),
              onCancel: () => _handleCancel(event.id, event.title),
            );
          },
        ),
      ),
    );
  }
}

// ── Approved event card ───────────────────────────────────────────────────────

// Design tokens for approved card
const _kApprovedChipBg = Color(0x1A22C55E); // green-500 @ 10%
const _kApprovedChipFg = Color(0xFF16A34A); // green-600

class _ApprovedEventCard extends StatelessWidget {
  const _ApprovedEventCard({
    required this.event,
    required this.isLoading,
    required this.onCancel,
  });

  final EventModel event;
  final bool isLoading;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateStr = DateFormat('EEE, d MMM yyyy').format(event.startTime);
    final timeStr =
        '${DateFormat('hh:mm a').format(event.startTime)}'
        ' – '
        '${DateFormat('hh:mm a').format(event.endTime)}';
    final venueName = event.venueName?.trim();
    final hasVenueId = event.venueId?.trim().isNotEmpty ?? false;
    final venueLabel = venueName != null && venueName.isNotEmpty
        ? venueName
        : hasVenueId
        ? 'Venue assigned'
        : null;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left: date column
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.info.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('MMM').format(event.startTime).toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.info,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  DateFormat('d').format(event.startTime),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.info,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 14),

          // Centre: details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title + APPROVED chip
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        event.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _kApprovedChipBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'APPROVED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _kApprovedChipFg,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),

                // Club name
                if (event.clubName != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.account_balance_outlined,
                        size: 12,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        event.clubName!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 8),

                // Date / time / venue meta
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    _MetaItem(
                      icon: Icons.calendar_today_rounded,
                      label: dateStr,
                    ),
                    _MetaItem(icon: Icons.schedule_rounded, label: timeStr),
                    if (venueLabel != null)
                      _MetaItem(
                        icon: Icons.location_on_outlined,
                        label: venueLabel,
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // Right: cancel button
          OutlinedButton.icon(
            onPressed: isLoading ? null : onCancel,
            icon: isLoading
                ? const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.danger,
                    ),
                  )
                : const Icon(Icons.cancel_outlined, size: 15),
            label: Text(isLoading ? 'Cancelling...' : 'Cancel'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: BorderSide(
                color: isLoading
                    ? AppColors.danger.withValues(alpha: 0.25)
                    : AppColors.danger.withValues(alpha: 0.5),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final metaColor = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: metaColor),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: metaColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
