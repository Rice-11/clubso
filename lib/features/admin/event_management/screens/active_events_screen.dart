/// Active Events Screen — Monitor and manage non-completed events.
///
/// Vercel-style light theme. Single unified view with persistent toolbar —
/// no tab switching means no filter reset and no redundant renders.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/controllers/navigation_controller.dart';
import '../../../../core/models/event_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/active_events_provider.dart';

// ── Design tokens ─────────────────────────────────────────────────────────

const _kBg = AppColors.grey;
const _kSurface = AppColors.white;
const _kBorder = AppColors.grey;
const _kText = AppColors.black;
const _kSubtext = AppColors.greyDark;
const _kBrand = AppColors.brand;

// ── Enums ─────────────────────────────────────────────────────────────────

enum TimeFilter {
  all('All Events'),
  today('Today'),
  thisWeek('This Week');

  const TimeFilter(this.label);
  final String label;
}

enum SortOption {
  dateDesc('Newest First'),
  dateAsc('Oldest First'),
  alphabetical('A → Z'),
  statusGrouped('By Status');

  const SortOption(this.label);
  final String label;
}

enum StatusFilter {
  all('All'),
  approved('Approved'),
  pending('Pending'),
  delayed('Delayed'),
  draft('Draft'),
  cancelled('Cancelled');

  const StatusFilter(this.label);
  final String label;

  bool matches(String status) => switch (this) {
        StatusFilter.all => true,
        StatusFilter.approved =>
          status == 'approved' || status == 'published',
        StatusFilter.pending => status == 'pending_approval',
        StatusFilter.delayed => status == 'delayed',
        StatusFilter.draft => status == 'draft',
        StatusFilter.cancelled => status == 'cancelled' || status == 'rejected',
      };
}

// ── Main Screen ────────────────────────────────────────────────────────────

class ActiveEventsScreen extends ConsumerStatefulWidget {
  const ActiveEventsScreen({super.key});

  @override
  ConsumerState<ActiveEventsScreen> createState() => _ActiveEventsScreenState();
}

class _ActiveEventsScreenState extends ConsumerState<ActiveEventsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  SortOption _sortOption = SortOption.dateDesc;
  StatusFilter _statusFilter = StatusFilter.all;
  TimeFilter _timeFilter = TimeFilter.all;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(
      () => setState(() => _searchQuery = _searchController.text.trim()),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(activeEventsProvider);

    return Scaffold(
      backgroundColor: _kBg,
      body: eventsAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: _kBrand)),
        error: (err, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
              const SizedBox(height: 16),
              const Text(
                'Failed to load events',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _kText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                err.toString(),
                style: const TextStyle(fontSize: 12, color: _kSubtext),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(activeEventsProvider),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (entries) {
          final timeFiltered = _applyTimeFilter(entries);
          final filtered = _applyFilters(entries);

          final approvedCount = timeFiltered
              .where((e) =>
                  e.event.status == 'approved' ||
                  e.event.status == 'published')
              .length;
          final pendingCount = timeFiltered
              .where((e) => e.event.status == 'pending_approval')
              .length;
          final delayedCount = timeFiltered
              .where((e) => e.event.status == 'delayed')
              .length;

          return Column(
            children: [
              _Toolbar(
                searchController: _searchController,
                searchQuery: _searchQuery,
                sortOption: _sortOption,
                statusFilter: _statusFilter,
                timeFilter: _timeFilter,
                totalCount: timeFiltered.length,
                approvedCount: approvedCount,
                pendingCount: pendingCount,
                delayedCount: delayedCount,
                filteredCount: filtered.length,
                onSortChanged: (v) => setState(() => _sortOption = v),
                onStatusChanged: (v) => setState(() => _statusFilter = v),
                onTimeChanged: (v) => setState(() => _timeFilter = v),
                onClearSearch: () => _searchController.clear(),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ActiveEventCard(
                            entry: filtered[i],
                            onRefresh: () => setState(() {}),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<ActiveEventEntry> _applyTimeFilter(List<ActiveEventEntry> entries) =>
      entries.where((e) => switch (_timeFilter) {
            TimeFilter.all => true,
            TimeFilter.today => _isToday(e.event.startTime),
            TimeFilter.thisWeek => _isThisWeek(e.event.startTime),
          }).toList();

  List<ActiveEventEntry> _applyFilters(List<ActiveEventEntry> entries) {
    final q = _searchQuery.toLowerCase();
    var result = _applyTimeFilter(entries);

    if (q.isNotEmpty) {
      result = result
          .where((e) =>
              e.event.title.toLowerCase().contains(q) ||
              (e.event.clubName?.toLowerCase().contains(q) ?? false))
          .toList();
    }

    result =
        result.where((e) => _statusFilter.matches(e.event.status)).toList();

    const statusOrder = {
      'pending_approval': 0,
      'approved': 1,
      'published': 1,
      'delayed': 2,
      'draft': 3,
      'cancelled': 4,
    };

    switch (_sortOption) {
      case SortOption.dateAsc:
        result.sort(
            (a, b) => a.event.startTime.compareTo(b.event.startTime));
      case SortOption.dateDesc:
        result.sort(
            (a, b) => b.event.startTime.compareTo(a.event.startTime));
      case SortOption.alphabetical:
        result.sort((a, b) => a.event.title.compareTo(b.event.title));
      case SortOption.statusGrouped:
        result.sort((a, b) {
          final ao = statusOrder[a.event.status] ?? 999;
          final bo = statusOrder[b.event.status] ?? 999;
          return ao != bo
              ? ao.compareTo(bo)
              : a.event.startTime.compareTo(b.event.startTime);
        });
    }

    return result;
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _kSurface,
              shape: BoxShape.circle,
              border: Border.all(color: _kBorder),
            ),
            child: const Icon(Icons.event_busy, size: 40, color: _kSubtext),
          ),
          const SizedBox(height: 16),
          const Text(
            'No events found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: _kText,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try adjusting your filters or search.',
            style: TextStyle(fontSize: 13, color: _kSubtext),
          ),
        ],
      ),
    );
  }

  bool _isToday(DateTime t) {
    final now = DateTime.now().toLocal();
    final d = t.toLocal();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  bool _isThisWeek(DateTime t) {
    final now = DateTime.now().toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final nextWeek = today.add(Duration(days: 8 - today.weekday));
    final d = t.toLocal();
    // This week = from tomorrow through end of this week (excludes today)
    return !_isToday(t) &&
        d.isAfter(today) &&
        d.isBefore(nextWeek);
  }
}

// ── Toolbar ────────────────────────────────────────────────────────────────

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.searchController,
    required this.searchQuery,
    required this.sortOption,
    required this.statusFilter,
    required this.timeFilter,
    required this.totalCount,
    required this.approvedCount,
    required this.pendingCount,
    required this.delayedCount,
    required this.filteredCount,
    required this.onSortChanged,
    required this.onStatusChanged,
    required this.onTimeChanged,
    required this.onClearSearch,
  });

  final TextEditingController searchController;
  final String searchQuery;
  final SortOption sortOption;
  final StatusFilter statusFilter;
  final TimeFilter timeFilter;
  final int totalCount, approvedCount, pendingCount, delayedCount,
      filteredCount;
  final ValueChanged<SortOption> onSortChanged;
  final ValueChanged<StatusFilter> onStatusChanged;
  final ValueChanged<TimeFilter> onTimeChanged;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final showingAll =
        filteredCount == totalCount && searchQuery.isEmpty && statusFilter == StatusFilter.all;

    return Container(
      color: _kSurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Row 1: stat badges + count ───────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(
              children: [
                _StatBadge(
                  label: 'Approved',
                  count: approvedCount,
                  color: AppColors.success,
                ),
                const SizedBox(width: 8),
                _StatBadge(
                  label: 'Pending',
                  count: pendingCount,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 8),
                _StatBadge(
                  label: 'Delayed',
                  count: delayedCount,
                  color: AppColors.danger,
                ),
                const Spacer(),
                Text(
                  showingAll
                      ? '$totalCount event${totalCount == 1 ? '' : 's'}'
                      : '$filteredCount of $totalCount',
                  style: const TextStyle(
                    fontSize: 12,
                    color: _kSubtext,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ── Row 2: search + sort ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 36,
                    child: TextField(
                      controller: searchController,
                      style:
                          const TextStyle(fontSize: 13, color: _kText),
                      decoration: InputDecoration(
                        hintText: 'Search events or clubs…',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: _kSubtext.withValues(alpha: 0.6),
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          size: 16,
                          color: _kSubtext.withValues(alpha: 0.6),
                        ),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 14),
                                color: _kSubtext,
                                onPressed: onClearSearch,
                              )
                            : null,
                        filled: true,
                        fillColor: _kBg,
                        contentPadding: EdgeInsets.zero,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: _kBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: _kBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: _kBrand.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _SortButton(value: sortOption, onChanged: onSortChanged),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ── Row 3: time segment + status chips ───────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _TimeSegment(
                  selected: timeFilter,
                  onChanged: onTimeChanged,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (int i = 0;
                            i < StatusFilter.values.length;
                            i++) ...[
                          if (i != 0) const SizedBox(width: 6),
                          _FilterChip(
                            label: StatusFilter.values[i].label,
                            selected: statusFilter == StatusFilter.values[i],
                            onTap: () =>
                                onStatusChanged(StatusFilter.values[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: _kBorder),
        ],
      ),
    );
  }
}

// ── Toolbar widgets ────────────────────────────────────────────────────────

class _StatBadge extends StatelessWidget {
  const _StatBadge({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 5),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.value, required this.onChanged});

  final SortOption value;
  final ValueChanged<SortOption> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: _kBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<SortOption>(
          value: value,
          isDense: true,
          icon:
              const Icon(Icons.unfold_more, size: 14, color: _kSubtext),
          style: const TextStyle(fontSize: 12, color: _kText),
          items: SortOption.values
              .map((o) =>
                  DropdownMenuItem(value: o, child: Text(o.label)))
              .toList(),
          onChanged: (v) => v != null ? onChanged(v) : null,
        ),
      ),
    );
  }
}

class _TimeSegment extends StatelessWidget {
  const _TimeSegment({required this.selected, required this.onChanged});

  final TimeFilter selected;
  final ValueChanged<TimeFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      decoration: BoxDecoration(
        color: _kBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < TimeFilter.values.length; i++) ...[
            if (i != 0)
              Container(width: 1, height: 18, color: _kBorder),
            _SegmentButton(
              label: TimeFilter.values[i].label,
              selected: selected == TimeFilter.values[i],
              isFirst: i == 0,
              isLast: i == TimeFilter.values.length - 1,
              onTap: () => onChanged(TimeFilter.values[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final String label;
  final bool selected, isFirst, isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        height: double.infinity,
        decoration: BoxDecoration(
          color: selected ? _kBrand : Colors.transparent,
          borderRadius: BorderRadius.horizontal(
            left: isFirst ? const Radius.circular(7) : Radius.zero,
            right: isLast ? const Radius.circular(7) : Radius.zero,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.white : _kSubtext,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? _kBrand.withValues(alpha: 0.1) : _kBg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected
                ? _kBrand.withValues(alpha: 0.5)
                : _kBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: selected ? _kBrand : _kSubtext,
          ),
        ),
      ),
    );
  }
}

// ── Event Card ─────────────────────────────────────────────────────────────

class _ActiveEventCard extends ConsumerWidget {
  const _ActiveEventCard({required this.entry, required this.onRefresh});

  final ActiveEventEntry entry;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = entry.event;

    return Container(
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Left: status chip, title, club, meta ─────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status + club name on same row
                  Row(
                    children: [
                      _StatusChip(status: event.status),
                      if (event.clubName != null) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            event.clubName!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: _kSubtext,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _kText,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      _MetaItem(
                        icon: Icons.calendar_today_outlined,
                        label: DateFormat('EEE, d MMM yyyy')
                            .format(event.startTime),
                      ),
                      _MetaItem(
                        icon: Icons.schedule_outlined,
                        label: DateFormat('hh:mm a').format(event.startTime),
                      ),
                      if (_venueLabel(event) != null)
                        _MetaItem(
                          icon: Icons.location_on_outlined,
                          label: _venueLabel(event)!,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            // ── Right: registration count + actions ───────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _kBrand.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: _kBrand.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${entry.registrationCount}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _kBrand,
                        ),
                      ),
                      const Text(
                        'Registered',
                        style:
                            TextStyle(fontSize: 10, color: _kSubtext),
                      ),
                    ],
                  ),
                ),
                if (_buildActions(context, ref, event).isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ..._buildActions(context, ref, event),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String? _venueLabel(EventModel event) {
    final n = event.venueName?.trim();
    if (n != null && n.isNotEmpty) return n;
    final id = event.venueId?.trim();
    if (id != null && id.isNotEmpty) return 'Venue assigned';
    return null;
  }

  List<Widget> _buildActions(
    BuildContext context,
    WidgetRef ref,
    EventModel event,
  ) {
    if (event.status == 'pending_approval') {
      return [
        _ActionButton(
          label: 'View in Queue',
          icon: Icons.open_in_new,
          onPressed: () => ref
              .read(dashboardNavigationProvider.notifier)
              .navigateTo(DashboardDestination.eventQueue),
        ),
      ];
    }
    if (event.status == 'approved' || event.status == 'published') {
      return [
        _ActionButton(
          label: 'Delay',
          icon: Icons.schedule,
          onPressed: () => _showDelayDialog(context, ref),
        ),
        const SizedBox(height: 6),
        _ActionButton(
          label: 'Cancel',
          icon: Icons.close,
          onPressed: () => _showCancelDialog(context, ref),
          danger: true,
        ),
      ];
    }
    if (event.status == 'delayed') {
      return [
        _ActionButton(
          label: 'Cancel',
          icon: Icons.close,
          onPressed: () => _showCancelDialog(context, ref),
          danger: true,
        ),
      ];
    }
    return [];
  }

  Future<void> _showCancelDialog(
      BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.warning_amber_rounded,
              color: AppColors.danger, size: 24),
          SizedBox(width: 8),
          Text('Cancel Event?'),
        ]),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Event'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger),
            child: const Text('Cancel Event'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(cancelActiveEventProvider)(entry.event.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('✓ Event cancelled'),
          backgroundColor: AppColors.success,
        ));
      }
      onRefresh();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.danger,
        ));
      }
    }
  }

  Future<void> _showDelayDialog(
      BuildContext context, WidgetRef ref) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.schedule, color: AppColors.warning, size: 24),
          SizedBox(width: 8),
          Text('Delay Event'),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reason for delay (optional):'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'e.g., Waiting for venue confirmation',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delay'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(delayActiveEventProvider)(
        entry.event.id,
        reasonController.text,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('✓ Event delayed'),
          backgroundColor: AppColors.success,
        ));
      }
      onRefresh();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.danger,
        ));
      }
    }
  }
}

// ── Small reusable widgets ─────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      'approved' || 'published' => (AppColors.success, 'APPROVED'),
      'pending_approval' => (AppColors.warning, 'PENDING'),
      'delayed' => (AppColors.warning, 'DELAYED'),
      'cancelled' || 'rejected' => (AppColors.danger, 'CANCELLED'),
      'draft' => (_kSubtext, 'DRAFT'),
      _ => (_kSubtext, status.toUpperCase()),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.5,
        ),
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: _kSubtext.withValues(alpha: 0.7)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: _kSubtext)),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.danger = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : _kSubtext;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
