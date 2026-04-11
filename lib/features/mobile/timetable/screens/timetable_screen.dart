library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../event/models/models.dart';
import '../../event/providers/providers.dart';
import '../../profile/providers/profile_provider.dart';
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

  bool _clampInitialized = false;
  bool _advanceCheckStarted = false;

  static const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // Anchor to Monday of current week, normalized to midnight.
    final raw = now.subtract(Duration(days: now.weekday - 1));
    _weekStart = DateTime(raw.year, raw.month, raw.day);
    // Default day tab to today, clamped to Mon–Sun.
    _selectedDayIndex = (now.weekday - 1).clamp(0, 6);
  }

  List<DateTime> get _weekDays =>
      List.generate(7, (i) => _weekStart.add(Duration(days: i)));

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

  // Short label without year for the compact navigator chip.
  String get _shortWeekRangeLabel {
    final end = _weekStart.add(const Duration(days: 5));
    if (_weekStart.month == end.month) {
      return '${DateFormat('MMM d').format(_weekStart)}–'
          '${DateFormat('d').format(end)}';
    }
    return '${DateFormat('MMM d').format(_weekStart)} – '
        '${DateFormat('MMM d').format(end)}';
  }

  /// Snaps _weekStart into [firstWeekStart, lastWeekStart] when data loads.
  void _clampWeekToTimetable(TimetableState state) {
    final first = state.firstWeekStart;
    final last = state.lastWeekStart;
    if (first == null || last == null) return;

    DateTime clamped = _weekStart;
    if (_weekStart.isBefore(first)) clamped = first;
    if (_weekStart.isAfter(last)) clamped = last;

    if (clamped != _weekStart) {
      setState(() => _weekStart = clamped);
    }
  }

  /// Checks if the semester has ended and advances the student's semester/year
  /// in their profile — runs at most once per semester via a stored flag.
  Future<void> _checkAndAdvanceSemester() async {
    final ttNotifier = ref.read(timetableProvider.notifier);
    if (!(await ttNotifier.shouldAdvanceSemester())) return;
    await ttNotifier.markSemesterAdvanced();
    if (mounted) {
      await ref.read(profileProvider.notifier).advanceSemester();
    }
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
      // Reset clamp flag so it re-runs if a new timetable is imported.
      setState(() {
        _clampInitialized = false;
        _advanceCheckStarted = false;
      });
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// True when the day has any classes OR any active event registrations.
  bool _dayHasItems(DateTime day, List<EventRegistrationModel> regs) {
    final hasClass =
        ref.read(timetableProvider.notifier).entriesForDate(day).isNotEmpty;
    final hasEvent = regs.any((r) {
      final start = r.eventStartTime;
      return start != null && _isSameDay(start, day);
    });
    return hasClass || hasEvent;
  }

  void _prevDay() {
    final state = ref.read(timetableProvider);
    final firstWk = state.firstWeekStart;
    setState(() {
      if (_selectedDayIndex > 0) {
        _selectedDayIndex--;
      } else if (!state.hasData || firstWk == null || _weekStart.isAfter(firstWk)) {
        _weekStart = _weekStart.subtract(const Duration(days: 7));
        _selectedDayIndex = 6;
      }
    });
  }

  void _nextDay() {
    final state = ref.read(timetableProvider);
    final lastWk = state.lastWeekStart;
    setState(() {
      if (_selectedDayIndex < 6) {
        _selectedDayIndex++;
      } else if (!state.hasData || lastWk == null || _weekStart.isBefore(lastWk)) {
        _weekStart = _weekStart.add(const Duration(days: 7));
        _selectedDayIndex = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(timetableProvider);
    final profile = ref.watch(profileProvider).profile;

    // Fetch all event registrations for this user.
    final registrationsAsync = profile != null
        ? ref.watch(myEventsProvider(profile.profileId))
        : null;
    final allRegistrations =
        registrationsAsync?.asData?.value ?? const <EventRegistrationModel>[];

    // Active: registered/waitlisted/attended on non-cancelled published events.
    final activeRegistrations = allRegistrations.where((r) {
      if (r.status == RegistrationStatus.cancelled ||
          r.status == RegistrationStatus.missing) {
        return false;
      }
      final es = r.eventStatus;
      if (es == null) return true;
      return es == EventStatus.published ||
          es == EventStatus.delayed ||
          es == EventStatus.completed;
    }).toList();

    // One-time setup once timetable data is available.
    ref.listen<TimetableState>(timetableProvider, (prev, next) {
      if (!next.isLoading && next.hasData) {
        if (!_clampInitialized) {
          _clampInitialized = true;
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _clampWeekToTimetable(next));
        }
        if (!_advanceCheckStarted && next.isSemesterEnded) {
          _advanceCheckStarted = true;
          _checkAndAdvanceSemester();
        }
      }
    });

    // Compute navigation bounds.
    final firstWk = state.firstWeekStart;
    final lastWk = state.lastWeekStart;
    final canGoPrev =
        !state.hasData || firstWk == null || _weekStart.isAfter(firstWk);
    final canGoNext =
        !state.hasData || lastWk == null || _weekStart.isBefore(lastWk);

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
          : (!state.hasData && activeRegistrations.isEmpty)
              ? _EmptyState(
                  onSync: () => context.pushNamed(RouteNames.timetableImport))
              : _TimetableBody(
                  state: state,
                  registrations: activeRegistrations,
                  weekStart: _weekStart,
                  weekDays: _weekDays,
                  weekRangeLabel: _weekRangeLabel,
                  shortWeekRangeLabel: _shortWeekRangeLabel,
                  selectedDayIndex: _selectedDayIndex,
                  dayLabels: _dayLabels,
                  selectedDay: _selectedDay,
                  hasItems: (d) => _dayHasItems(d, activeRegistrations),
                  canGoPrev: canGoPrev,
                  canGoNext: canGoNext,
                  onPrevWeek: () => setState(() {
                    _weekStart = _weekStart.subtract(const Duration(days: 7));
                    _selectedDayIndex = 0;
                  }),
                  onNextWeek: () => setState(() {
                    _weekStart = _weekStart.add(const Duration(days: 7));
                    _selectedDayIndex = 0;
                  }),
                  onDaySelected: (i) => setState(() => _selectedDayIndex = i),
                  onPrevDay: _prevDay,
                  onNextDay: _nextDay,
                ),
    );
  }
}

// ── Body when data exists ──────────────────────────────────────────────────

class _TimetableBody extends ConsumerWidget {
  const _TimetableBody({
    required this.state,
    required this.registrations,
    required this.weekStart,
    required this.weekDays,
    required this.weekRangeLabel,
    required this.shortWeekRangeLabel,
    required this.selectedDayIndex,
    required this.dayLabels,
    required this.selectedDay,
    required this.hasItems,
    required this.canGoPrev,
    required this.canGoNext,
    required this.onPrevWeek,
    required this.onNextWeek,
    required this.onDaySelected,
    required this.onPrevDay,
    required this.onNextDay,
  });

  final TimetableState state;
  final List<EventRegistrationModel> registrations;
  final DateTime weekStart;
  final List<DateTime> weekDays;
  final String weekRangeLabel;
  final String shortWeekRangeLabel;
  final int selectedDayIndex;
  final List<String> dayLabels;
  final DateTime selectedDay;
  final bool Function(DateTime) hasItems;
  final bool canGoPrev;
  final bool canGoNext;
  final VoidCallback onPrevWeek;
  final VoidCallback onNextWeek;
  final void Function(int) onDaySelected;
  final VoidCallback onPrevDay;
  final VoidCallback onNextDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final classes = ref
        .read(timetableProvider.notifier)
        .entriesForDate(selectedDay);
    final now =
        ref.watch(timetableDateTickerProvider).asData?.value ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Events for the selected day.
    final eventsForDay = registrations.where((r) {
      final start = r.eventStartTime;
      return start != null && _isSameDay(start, selectedDay);
    }).toList();

    // Merge classes and events into a single time-sorted list.
    final allItems = <({bool isEvent, TimetableEntry? c, EventRegistrationModel? e})>[
      ...classes.map((c) => (isEvent: false, c: c, e: null as EventRegistrationModel?)),
      ...eventsForDay.map((e) => (isEvent: true, c: null as TimetableEntry?, e: e)),
    ];
    allItems.sort((a, b) {
      final aMin = a.isEvent
          ? a.e!.eventStartTime!.hour * 60 + a.e!.eventStartTime!.minute
          : a.c!.startMinutes;
      final bMin = b.isEvent
          ? b.e!.eventStartTime!.hour * 60 + b.e!.eventStartTime!.minute
          : b.c!.startMinutes;
      return aMin.compareTo(bMin);
    });

    // Week number for the viewed week — regex parse with index fallback.
    final viewedWeekNum = state.weekNumberFor(weekStart) ??
        state.weekIndexFor(weekStart);

    // Week number today falls in — same dual strategy.
    final todayWeekNum =
        state.weekNumberFor(today) ?? state.weekIndexFor(today);

    return Column(
      children: [
        // ── Header: semester progress (only when class data is synced) ─
        if (state.hasData)
          _TimetableHeader(state: state, todayWeekNum: todayWeekNum),

        // ── Week navigator pill ──────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(50),
              border: Border.all(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              children: [
                // Left arrow
                GestureDetector(
                  onTap: canGoPrev ? onPrevWeek : null,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 56,
                    height: 50,
                    child: Center(
                      child: Icon(
                        Icons.arrow_back_rounded,
                        size: 18,
                        color: canGoPrev
                            ? theme.colorScheme.onSurface
                            : AppColors.grey,
                      ),
                    ),
                  ),
                ),
                // Week label
                Expanded(
                  child: Text(
                    viewedWeekNum != null
                        ? 'Week $viewedWeekNum,  $shortWeekRangeLabel'
                        : shortWeekRangeLabel,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                // Right arrow
                GestureDetector(
                  onTap: canGoNext ? onNextWeek : null,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 56,
                    height: 50,
                    child: Center(
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: canGoNext
                            ? theme.colorScheme.onSurface
                            : AppColors.grey,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Day tabs — fill full width ────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            height: 60,
            child: Row(
              children: List.generate(dayLabels.length, (i) {
                final day = weekDays[i];
                final isSelected = i == selectedDayIndex;
                final isToday = _isSameDay(day, today);
                final hasActivity = hasItems(day);

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: i == 0 ? 0 : 4,
                      right: i == dayLabels.length - 1 ? 0 : 4,
                    ),
                    child: GestureDetector(
                      onTap: () => onDaySelected(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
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
                                fontSize: 10,
                                color: isSelected
                                    ? AppColors.white
                                    : AppColors.greyDark,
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
                            AnimatedOpacity(
                              opacity: hasActivity ? 1 : 0,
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
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // ── Combined class + event list ───────────────────────────────
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (details) {
              if (details.primaryVelocity == null) return;
              if (details.primaryVelocity! < -200) {
                onNextDay();
              } else if (details.primaryVelocity! > 200) {
                onPrevDay();
              }
            },
            child: allItems.isEmpty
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
                          'No classes or events',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    itemCount: allItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, i) {
                      final item = allItems[i];
                      return item.isEvent
                          ? _EventCard(registration: item.e!)
                          : _ClassCard(entry: item.c!);
                    },
                  ),
          ),
        ),
      ],
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ── Timetable header: label row + large progress pill ─────────────────────

class _TimetableHeader extends ConsumerWidget {
  const _TimetableHeader({
    required this.state,
    required this.todayWeekNum,
  });

  final TimetableState state;
  final int? todayWeekNum;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(profileProvider).profile;
    final total = state.totalWeeks;
    final ended = state.isSemesterEnded;

    // "Year 3 Semester 1"
    final yr = profile?.yearOfStudy;
    final sm = profile?.semester;
    final academicLabel = [
      if (yr != null) 'Year $yr',
      if (sm != null) 'Semester $sm',
    ].join(' ');

    // "Synced March 28"
    final syncStr = state.lastSync != null
        ? 'Synced ${DateFormat('MMMM d').format(state.lastSync!)}'
        : '';

    // Progress value and in-pill label
    final double progress;
    final String pillLabel;
    if (ended) {
      progress = 1.0;
      pillLabel = 'Semester Complete';
    } else if (total > 0 && todayWeekNum != null) {
      progress = (todayWeekNum! / total).clamp(0.0, 1.0);
      pillLabel = '${(progress * 100).round()}% Done';
    } else {
      progress = 0.0;
      pillLabel = '';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Label row ──────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  academicLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (syncStr.isNotEmpty)
                Text(
                  syncStr,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // ── Progress pill ───────────────────────────────────────
          LayoutBuilder(
            builder: (context, constraints) {
              final totalWidth = constraints.maxWidth;
              final fillWidth =
                  (totalWidth * progress).clamp(0.0, totalWidth);

              return ClipRRect(
                borderRadius: BorderRadius.circular(50),
                child: SizedBox(
                  height: 44,
                  child: Stack(
                    children: [
                      // Track
                      Container(color: AppColors.grey),
                      // Fill
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOut,
                        width: fillWidth,
                        color: ended ? AppColors.greyDark : AppColors.brand,
                      ),
                      // "77% Done" text inside the fill
                      if (pillLabel.isNotEmpty)
                        Positioned(
                          left: 18,
                          top: 0,
                          bottom: 0,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              pillLabel,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Class Card ─────────────────────────────────────────────────────────────

// Purple is not in AppColors — used only for the Lecture session type tag.
const _lectureColor = Color(0xFF9B59B6);

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.entry});

  final TimetableEntry entry;

  /// Returns the tag color for each session type.
  Color _tagColor() {
    switch (entry.sessionType) {
      case 'L':
        return _lectureColor;
      case 'T':
        return AppColors.info;
      case 'P':
        return AppColors.success;
      default:
        return AppColors.greyDark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tagColor = _tagColor();

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.grey),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ─────────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.displayTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (entry.subjectName.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          entry.subjectCode,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Status tag — exact _StatusTag pattern from UI catalogue:
                // full pill (radius 50), 18% fill + 1px border, w600 12sp.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: tagColor.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(50),
                    border: Border.all(color: tagColor, width: 1),
                  ),
                  child: Text(
                    entry.sessionTypeLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tagColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // ── Time ───────────────────────────────────────────────
            Row(
              children: [
                Icon(Icons.access_time_rounded, size: 14, color: AppColors.greyDark),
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

            if (entry.isReplacement) ...[
              const SizedBox(height: 8),
              // Replacement chip also follows _StatusTag pattern.
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(50),
                  border: Border.all(color: AppColors.warning, width: 1),
                ),
                child: Text(
                  entry.replacesDate != null
                      ? 'Replaces ${entry.replacesDate}'
                      : 'Replacement class',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.warning,
                    fontSize: 12,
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

// ── Event Card ─────────────────────────────────────────────────────────────

class _EventCard extends StatelessWidget {
  const _EventCard({required this.registration});

  final EventRegistrationModel registration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = registration;

    // Status tag config.
    final Color tagColor;
    final String tagLabel;
    switch (r.status) {
      case RegistrationStatus.waitlisted:
        tagColor = AppColors.warning;
        tagLabel = 'Waitlisted';
      case RegistrationStatus.attended:
        tagColor = AppColors.success;
        tagLabel = 'Attended';
      default:
        tagColor = AppColors.brand;
        tagLabel = 'Event';
    }

    // Time strings.
    final timeFmt = DateFormat('h:mm a');
    final startStr = r.eventStartTime != null ? timeFmt.format(r.eventStartTime!) : '';
    final endStr = r.eventEndTime != null ? timeFmt.format(r.eventEndTime!) : '';
    final timeStr = [startStr, endStr].where((s) => s.isNotEmpty).join(' – ');

    // Venue string.
    final venueStr = (r.eventIsOnline == true)
        ? 'Online'
        : (r.eventVenueName ?? '');

    return GestureDetector(
      onTap: () => context.pushNamed(
        RouteNames.eventDetail,
        pathParameters: {'id': r.eventId},
      ),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.grey),
        ),
        child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Header row ───────────────────────────
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.eventTitle ?? 'Event',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (r.clubName != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      r.clubName!,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: AppColors.greyDark,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: tagColor.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(50),
                                border: Border.all(color: tagColor, width: 1),
                              ),
                              child: Text(
                                tagLabel,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: tagColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // ── Time ─────────────────────────────────
                        if (timeStr.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                size: 14,
                                color: AppColors.greyDark,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                timeStr,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.greyDark,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],

                        // ── Venue ─────────────────────────────────
                        if (venueStr.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                r.eventIsOnline == true
                                    ? Icons.videocam_outlined
                                    : Icons.location_on_outlined,
                                size: 14,
                                color: AppColors.greyDark,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  venueStr,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.greyDark,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],

                        // ── Delayed chip ──────────────────────────
                        if (r.eventStatus == EventStatus.delayed) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(50),
                              border: Border.all(
                                color: AppColors.warning,
                                width: 1,
                              ),
                            ),
                            child: Text(
                              'Delayed',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.warning,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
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
            AppFilledButton(
              onPressed: onSync,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.sync_rounded),
                  SizedBox(width: 8),
                  Text('Sync Timetable'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
