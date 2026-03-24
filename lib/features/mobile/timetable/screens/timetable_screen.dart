library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../models/timetable_entry_model.dart';
import '../providers/timetable_providers.dart';

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  late DateTime _weekStart;
  int _selectedDayIndex = 0;

  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // Anchor to Monday of the current week (weekday 1=Mon)
    _weekStart = now.subtract(Duration(days: now.weekday - 1));
    // Default selection to today, clamped to Mon–Sat
    _selectedDayIndex = (now.weekday - 1).clamp(0, 5);
  }

  List<DateTime> get _weekDays =>
      List.generate(6, (i) => _weekStart.add(Duration(days: i)));

  DateTime get _selectedDay => _weekDays[_selectedDayIndex];

  String get _weekRangeLabel {
    final end = _weekStart.add(const Duration(days: 5));
    if (_weekStart.month == end.month) {
      return '${DateFormat('MMM d').format(_weekStart)}–'
          '${DateFormat('d, yyyy').format(end)}';
    }
    return '${DateFormat('MMM d').format(_weekStart)} – '
        '${DateFormat('MMM d, yyyy').format(end)}';
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear timetable?'),
        content: const Text(
          'This will remove all imported class data. You can re-sync at any time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(timetableProvider.notifier).clear();
    }
  }

  bool _dayHasClasses(DateTime day, List<TimetableEntry> all) {
    final repo =
        ref.read(timetableProvider.notifier).entriesForDate(day);
    return repo.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(timetableProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Timetable'),
        actions: [
          if (state.hasData)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
              tooltip: 'Clear timetable',
              onPressed: () => _confirmDelete(context, ref),
            ),
          IconButton(
            icon: const Icon(Icons.sync_rounded, size: 20),
            tooltip: 'Sync timetable',
            onPressed: () => context.pushNamed(RouteNames.timetableImport),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : !state.hasData
              ? _EmptyState(onSync: () =>
                    context.pushNamed(RouteNames.timetableImport))
              : _TimetableBody(
                  state: state,
                  weekStart: _weekStart,
                  weekDays: _weekDays,
                  weekRangeLabel: _weekRangeLabel,
                  selectedDayIndex: _selectedDayIndex,
                  dayLabels: _dayLabels,
                  selectedDay: _selectedDay,
                  hasClasses: (d) => _dayHasClasses(d, state.entries),
                  onPrevWeek: () => setState(() {
                    _weekStart = _weekStart.subtract(const Duration(days: 7));
                    _selectedDayIndex = 0;
                  }),
                  onNextWeek: () => setState(() {
                    _weekStart = _weekStart.add(const Duration(days: 7));
                    _selectedDayIndex = 0;
                  }),
                  onDaySelected: (i) => setState(() => _selectedDayIndex = i),
                ),
    );
  }
}

// ── Body when data exists ──────────────────────────────────────────────────

class _TimetableBody extends ConsumerWidget {
  const _TimetableBody({
    required this.state,
    required this.weekStart,
    required this.weekDays,
    required this.weekRangeLabel,
    required this.selectedDayIndex,
    required this.dayLabels,
    required this.selectedDay,
    required this.hasClasses,
    required this.onPrevWeek,
    required this.onNextWeek,
    required this.onDaySelected,
  });

  final TimetableState state;
  final DateTime weekStart;
  final List<DateTime> weekDays;
  final String weekRangeLabel;
  final int selectedDayIndex;
  final List<String> dayLabels;
  final DateTime selectedDay;
  final bool Function(DateTime) hasClasses;
  final VoidCallback onPrevWeek;
  final VoidCallback onNextWeek;
  final void Function(int) onDaySelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final classes = ref
        .read(timetableProvider.notifier)
        .entriesForDate(selectedDay);

    // Compute week number and full label for the viewed week
    final weekNum = state.weekNumberFor(weekStart);
    final totalWks = state.totalWeeks;
    final fullWeekLabel = weekNum != null && totalWks > 0
        ? 'Week $weekNum of $totalWks · $weekRangeLabel'
        : weekNum != null
            ? 'Week $weekNum · $weekRangeLabel'
            : weekRangeLabel;

    return Column(
      children: [
        // ── Semester / sync row ──────────────────────────────────────
        if (state.formattedSemester.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    state.formattedSemester,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (state.lastSync != null)
                  Text(
                    'Synced ${DateFormat('MMM d').format(state.lastSync!)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),

        // ── Semester ended banner ────────────────────────────────────
        if (state.isSemesterEnded)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.grey.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.grey),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: AppColors.greyDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Semester ended — re-sync to load the next one.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // ── Week navigator ───────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: onPrevWeek,
                style: IconButton.styleFrom(
                  foregroundColor: AppColors.greyDark,
                ),
              ),
              Expanded(
                child: Text(
                  fullWeekLabel,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: onNextWeek,
                style: IconButton.styleFrom(
                  foregroundColor: AppColors.greyDark,
                ),
              ),
            ],
          ),
        ),

        // ── Day tabs ─────────────────────────────────────────────────
        SizedBox(
          height: 60,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 6,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final day = weekDays[i];
              final isSelected = i == selectedDayIndex;
              final isToday = _isToday(day);
              final hasCls = hasClasses(day);

              return GestureDetector(
                onTap: () => onDaySelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.brand
                        : AppColors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(12),
                    border: isToday && !isSelected
                        ? Border.all(color: AppColors.brand, width: 1.5)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        dayLabels[i],
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isSelected ? AppColors.white : AppColors.greyDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${day.day}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isSelected ? AppColors.white : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      // Dot indicator if classes exist
                      AnimatedOpacity(
                        opacity: hasCls ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? AppColors.white.withValues(alpha: 0.8)
                                : AppColors.brand,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // ── Class list ───────────────────────────────────────────────
        Expanded(
          child: classes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.free_breakfast_outlined,
                        size: 40,
                        color: AppColors.greyDark,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No classes',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  itemCount: classes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _ClassCard(entry: classes[i]),
                ),
        ),
      ],
    );
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }
}

// ── Class Card ─────────────────────────────────────────────────────────────

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.entry});

  final TimetableEntry entry;

  Color _typeColor() {
    switch (entry.sessionType) {
      case 'L':
        return AppColors.brand;
      case 'P':
        return AppColors.award;
      case 'T':
        return AppColors.greyDark;
      default:
        return AppColors.greyDark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _typeColor();

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border(
          left: BorderSide(color: color, width: 4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ─────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.subjectCode,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                // Session type badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    entry.sessionTypeLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // ── Time ───────────────────────────────────────────────
            Row(
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 14,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 4),
                Text(
                  '${entry.startTime} – ${entry.endTime}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),

            if (entry.lecturer.isNotEmpty || entry.venue.isNotEmpty) ...[
              const SizedBox(height: 4),
              // ── Lecturer · Venue ──────────────────────────────────
              Row(
                children: [
                  Icon(Icons.person_outline, size: 14, color: AppColors.greyDark),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      [entry.lecturer, entry.venue]
                          .where((s) => s.isNotEmpty)
                          .join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],

            // ── Replacement chip ───────────────────────────────────
            if (entry.isReplacement) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.award.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  entry.replacesDate != null
                      ? 'Replaces ${entry.replacesDate}'
                      : 'Replacement class',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.award,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Empty State ────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onSync});

  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_month_outlined,
              size: 72,
              color: AppColors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              'No timetable synced',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sync your TARUMT timetable to see all 14 weeks of classes here and get conflict warnings for club events.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              icon: const Icon(Icons.sync_rounded),
              label: const Text('Sync Timetable'),
              onPressed: onSync,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brand,
                foregroundColor: AppColors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
