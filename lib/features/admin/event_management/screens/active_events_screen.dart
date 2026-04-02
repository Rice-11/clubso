/// Active Events Screen — Monitor and manage non-completed events.
///
/// Shows all events that are not completed (draft, pending, approved, published, delayed, cancelled).
/// Admins can search, filter, sort, and perform actions: cancel, delay, or view in queue (for pending).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/controllers/navigation_controller.dart';
import '../../../../core/models/event_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/active_events_provider.dart';

// ── Enums ─────────────────────────────────────────────────────────────────

enum EventTabFilter {
  today('Happening Today'),
  thisWeek('This Week'),
  all('All Events');

  const EventTabFilter(this.label);
  final String label;
}

enum SortOption {
  dateAsc('Oldest First'),
  dateDesc('Newest First'),
  alphabetical('A-Z'),
  statusGrouped('Status');

  const SortOption(this.label);
  final String label;
}

enum StatusFilter {
  all('All'),
  approved('Approved / Published'),
  pending('Pending'),
  delayed('Delayed'),
  draft('Draft'),
  cancelled('Cancelled');

  const StatusFilter(this.label);
  final String label;

  bool matches(String status) {
    return switch (this) {
      StatusFilter.all => true,
      StatusFilter.approved => status == 'approved' || status == 'published',
      StatusFilter.pending => status == 'pending_approval',
      StatusFilter.delayed => status == 'delayed',
      StatusFilter.draft => status == 'draft',
      StatusFilter.cancelled => status == 'cancelled' || status == 'rejected',
    };
  }
}

// ── Main Screen ────────────────────────────────────────────────────────────

/// Active Events Screen with tabs for Today, This Week, and All.
class ActiveEventsScreen extends ConsumerStatefulWidget {
  const ActiveEventsScreen({super.key});

  @override
  ConsumerState<ActiveEventsScreen> createState() => _ActiveEventsScreenState();
}

class _ActiveEventsScreenState extends ConsumerState<ActiveEventsScreen> with SingleTickerProviderStateMixin {
  late TextEditingController _searchController;
  late TabController _tabController;
  String _searchQuery = '';
  SortOption _sortOption = SortOption.dateAsc;
  StatusFilter _statusFilter = StatusFilter.all;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _searchController = TextEditingController();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.trim());
    });
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    // Reset filters when switching tabs
    setState(() {
      _searchQuery = '';
      _searchController.clear();
      _statusFilter = StatusFilter.all;
      _sortOption = SortOption.dateAsc;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(activeEventsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: eventsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, st) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 48, color: colorScheme.error),
              const SizedBox(height: 16),
              Text('Failed to load events', style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 8),
              Text(err.toString(), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => ref.invalidate(activeEventsProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (entries) => Column(
          children: [
            // ── Tab bar ──
            Material(
              color: colorScheme.surface,
              child: TabBar(
                controller: _tabController,
                tabs: EventTabFilter.values
                    .map((filter) => Tab(text: filter.label))
                    .toList(),
                indicatorColor: AppColors.brand,
                labelColor: AppColors.brand,
                unselectedLabelColor: colorScheme.onSurfaceVariant,
              ),
            ),
            // ── Tab content ──
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildTabContent(context, entries, EventTabFilter.today),
                  _buildTabContent(context, entries, EventTabFilter.thisWeek),
                  _buildTabContent(context, entries, EventTabFilter.all),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent(
    BuildContext context,
    List<ActiveEventEntry> entries,
    EventTabFilter tabFilter,
  ) {
    // Filter by tab (today/this week/all)
    final tabFiltered = entries.where((e) {
      switch (tabFilter) {
        case EventTabFilter.today:
          return _isEventToday(e.event.startTime);
        case EventTabFilter.thisWeek:
          return _isEventThisWeek(e.event.startTime);
        case EventTabFilter.all:
          return true;
      }
    }).toList();

    final filtered = _getFilteredAndSortedEvents(tabFiltered);
    final colorScheme = Theme.of(context).colorScheme;


    // Summary counts (all entries, not just this tab)
    final approvedCount = entries.where((e) => e.event.status == 'approved' || e.event.status == 'published').length;
    final pendingCount = entries.where((e) => e.event.status == 'pending_approval').length;
    final delayedCount = entries.where((e) => e.event.status == 'delayed').length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── Summary chips (centered) ──
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  _SummaryChip(label: 'Approved', count: approvedCount, color: AppColors.success),
                  _SummaryChip(label: 'Pending', count: pendingCount, color: AppColors.warning),
                  _SummaryChip(label: 'Delayed', count: delayedCount, color: const Color(0xFFEA580C)),
                ],
              ),
              const SizedBox(height: 24),

              // ── Search bar (centered max-width) ──
              SizedBox(
                width: 400,
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search events...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Filter chips (centered) ──
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final filter in StatusFilter.values)
                    FilterChip(
                      label: Text(filter.label),
                      selected: _statusFilter == filter,
                      onSelected: (_) => setState(() => _statusFilter = filter),
                      backgroundColor: colorScheme.surfaceContainerHigh,
                      selectedColor: AppColors.brand.withValues(alpha: 0.3),
                      labelStyle: TextStyle(
                        color: _statusFilter == filter ? AppColors.brand : null,
                        fontWeight: _statusFilter == filter ? FontWeight.w600 : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Sort dropdown (centered) ──
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Sort: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    DropdownButton<SortOption>(
                      value: _sortOption,
                      items: SortOption.values
                          .map((opt) => DropdownMenuItem(value: opt, child: Text(opt.label)))
                          .toList(),
                      onChanged: (opt) => setState(() => _sortOption = opt ?? SortOption.dateAsc),
                      underline: const SizedBox(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Events list (centered) ──
              if (filtered.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(48),
                    child: Column(
                      children: [
                        Icon(Icons.event_busy, size: 48, color: colorScheme.outline),
                        const SizedBox(height: 16),
                        Text(
                          'No events found',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try adjusting your filters or search',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return _ActiveEventCard(entry: filtered[index], onRefresh: () => setState(() {}));
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isEventToday(DateTime eventTime) {
    final now = DateTime.now();
    final eventDate = eventTime.toLocal();
    final todayDate = now.toLocal();
    return eventDate.year == todayDate.year &&
        eventDate.month == todayDate.month &&
        eventDate.day == todayDate.day;
  }

  bool _isEventThisWeek(DateTime eventTime) {
    final now = DateTime.now();
    final eventDate = eventTime.toLocal();
    final todayDate = now.toLocal();
    final endOfWeek = todayDate.add(Duration(days: 7 - todayDate.weekday));

    return !_isEventToday(eventTime) &&
        eventDate.isAfter(todayDate) &&
        eventDate.isBefore(endOfWeek.add(const Duration(days: 1)));
  }

  List<ActiveEventEntry> _getFilteredAndSortedEvents(List<ActiveEventEntry> entries) {
    var filtered = entries
        .where((e) =>
            e.event.title.toLowerCase().contains(_searchQuery) ||
            (e.event.clubName?.toLowerCase().contains(_searchQuery) ?? false))
        .where((e) => _statusFilter.matches(e.event.status))
        .toList();

    switch (_sortOption) {
      case SortOption.dateAsc:
        filtered.sort((a, b) => a.event.startTime.compareTo(b.event.startTime));
      case SortOption.dateDesc:
        filtered.sort((a, b) => b.event.startTime.compareTo(a.event.startTime));
      case SortOption.alphabetical:
        filtered.sort((a, b) => a.event.title.compareTo(b.event.title));
      case SortOption.statusGrouped:
        filtered.sort((a, b) {
          final statusOrder = {'pending_approval': 0, 'approved': 1, 'published': 1, 'delayed': 2, 'draft': 3, 'cancelled': 4};
          final aOrder = statusOrder[a.event.status] ?? 999;
          final bOrder = statusOrder[b.event.status] ?? 999;
          if (aOrder != bOrder) return aOrder.compareTo(bOrder);
          return a.event.startTime.compareTo(b.event.startTime);
        });
    }

    return filtered;
  }
}

// ── Summary Chip ───────────────────────────────────────────────────────────

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label, required this.count, required this.color});

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(width: 6),
          Text('$count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

// ── Active Event Card ──────────────────────────────────────────────────────

class _ActiveEventCard extends ConsumerWidget {
  const _ActiveEventCard({required this.entry, required this.onRefresh});

  final ActiveEventEntry entry;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = entry.event;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header: Status + Title ──
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StatusChip(status: event.status),
                        const SizedBox(height: 8),
                        Text(
                          event.title,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (event.clubName != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            event.clubName!,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.outline),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  // ── Registration badge ──
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${entry.registrationCount}',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Registered',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // ── Metadata ──
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _MetaChip(
                    icon: Icons.calendar_today,
                    label: DateFormat('MMM d, yyyy').format(event.startTime),
                  ),
                  _MetaChip(
                    icon: Icons.access_time,
                    label: DateFormat('HH:mm').format(event.startTime),
                  ),
                  if (event.venueId != null)
                    _MetaChip(
                      icon: Icons.location_on,
                      label: 'Venue: ${event.venueId}',
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Actions ──
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: _buildActions(context, ref, event),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildActions(BuildContext context, WidgetRef ref, EventModel event) {
    final actions = <Widget>[];

    if (event.status == 'pending_approval') {
      actions.add(
        OutlinedButton.icon(
          onPressed: () {
            ref.read(dashboardNavigationProvider.notifier).navigateTo(DashboardDestination.eventQueue);
          },
          icon: const Icon(Icons.open_in_new, size: 16),
          label: const Text('View in Queue'),
        ),
      );
    } else if (event.status == 'approved' || event.status == 'published') {
      actions.addAll([
        OutlinedButton.icon(
          onPressed: () => _showDelayDialog(context, ref),
          icon: const Icon(Icons.schedule, size: 16),
          label: const Text('Delay'),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () => _showCancelDialog(context, ref),
          icon: const Icon(Icons.close, size: 16),
          label: const Text('Cancel'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
        ),
      ]);
    } else if (event.status == 'delayed') {
      actions.add(
        FilledButton.icon(
          onPressed: () => _showCancelDialog(context, ref),
          icon: const Icon(Icons.close, size: 16),
          label: const Text('Cancel'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
        ),
      );
    }

    return actions;
  }

  Future<void> _showCancelDialog(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 24), SizedBox(width: 8), Text('Cancel Event?')],
        ),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Keep Event')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Cancel Event'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(cancelActiveEventProvider(entry.event.id).future);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✓ Event cancelled'), backgroundColor: AppColors.success),
        );
      }
      onRefresh();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    }
  }

  Future<void> _showDelayDialog(BuildContext context, WidgetRef ref) async {
    final reasonController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [Icon(Icons.schedule, color: AppColors.warning, size: 24), SizedBox(width: 8), Text('Delay Event')],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Reason for delay (optional):'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'e.g., Waiting for venue confirmation',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delay'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(delayActiveEventProvider((eventId: entry.event.id, reason: reasonController.text)).future);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✓ Event delayed'), backgroundColor: AppColors.success),
        );
      }
      onRefresh();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    }
  }
}

// ── Status Chip ────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  Color _getStatusColor() {
    return switch (status) {
      'approved' || 'published' => AppColors.success,
      'pending_approval' => AppColors.warning,
      'delayed' => const Color(0xFFEA580C),
      'cancelled' || 'rejected' => AppColors.danger,
      _ => const Color(0xFF64748B),
    };
  }

  String _getStatusLabel() {
    return switch (status) {
      'pending_approval' => 'PENDING',
      'approved' => 'APPROVED',
      'published' => 'PUBLISHED',
      'delayed' => 'DELAYED',
      'cancelled' => 'CANCELLED',
      'rejected' => 'REJECTED',
      'draft' => 'DRAFT',
      _ => status.toUpperCase(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = _getStatusColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(6)),
      child: Text(
        _getStatusLabel(),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.3),
      ),
    );
  }
}

// ── Meta Chip ──────────────────────────────────────────────────────────────

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Theme.of(context).colorScheme.outline),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.outline),
        ),
      ],
    );
  }
}
