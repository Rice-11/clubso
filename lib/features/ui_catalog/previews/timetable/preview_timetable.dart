import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import 'preview_timetable_webview.dart';

// Mock timetable entries for the selected day (Wednesday 19 Mar 2025)
const _kClasses = [
  {
    'subjectCode': 'BACS2023',
    'sessionType': 'L',
    'sessionLabel': 'Lecture',
    'startTime': '8:00 AM',
    'endTime': '10:00 AM',
    'lecturer': 'Dr. Tan Wei Ming',
    'venue': 'B301',
    'isReplacement': false,
    'replacesDate': null,
    'typeColor': AppColors.brand,
  },
  {
    'subjectCode': 'BACS2033',
    'sessionType': 'P',
    'sessionLabel': 'Practical',
    'startTime': '10:00 AM',
    'endTime': '12:00 PM',
    'lecturer': 'Ms. Lim Shu Yin',
    'venue': 'Lab A102',
    'isReplacement': false,
    'replacesDate': null,
    'typeColor': AppColors.award,
  },
  {
    'subjectCode': 'BACS3013',
    'sessionType': 'T',
    'sessionLabel': 'Tutorial',
    'startTime': '2:00 PM',
    'endTime': '4:00 PM',
    'lecturer': 'Mr. Ahmad Farid',
    'venue': 'C204',
    'isReplacement': true,
    'replacesDate': '2025-03-12',
    'typeColor': AppColors.greyDark,
  },
];

// Day labels
const _kDayLabels = ['M', 'T', 'W', 'T', 'F', 'S'];

class PreviewTimetable extends StatefulWidget {
  const PreviewTimetable({super.key});

  @override
  State<PreviewTimetable> createState() => _PreviewTimetableState();
}

class _PreviewTimetableState extends State<PreviewTimetable> {
  // Anchor to a fixed week for mock: Mon 17 Mar 2025
  final _weekStart = DateTime(2025, 3, 17);
  int _selectedDayIndex = 2; // Wednesday
  bool _semesterEnded = false;

  List<DateTime> get _weekDays =>
      List.generate(6, (i) => _weekStart.add(Duration(days: i)));

  // Week label with number — mirrors the real screen format
  String get _weekRangeLabel => 'Week 5 of 14 · Mar 17–22, 2025';

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  // Only Wednesday has mock classes
  bool _dayHasClasses(int index) => index == 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Timetable'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'Clear timetable',
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Sync timetable',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const PreviewTimetableWebview(),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Preview control ──────────────────────────────────────────
          _PreviewToggle(
            label: 'Semester ended',
            value: _semesterEnded,
            onChanged: (v) => setState(() => _semesterEnded = v),
          ),

          // ── Semester / sync row ──────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Year 2025 · Sem 1',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  'Synced Mar 15',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // ── Semester ended banner ────────────────────────────────────
          if (_semesterEnded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                  onPressed: () {},
                  style: IconButton.styleFrom(
                    foregroundColor: AppColors.greyDark,
                  ),
                ),
                Expanded(
                  child: Text(
                    _weekRangeLabel,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () {},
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
                final day = _weekDays[i];
                final isSelected = i == _selectedDayIndex;
                final isToday = _isToday(day);
                final hasCls = _dayHasClasses(i);

                return GestureDetector(
                  onTap: () =>
                      setState(() => _selectedDayIndex = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 44,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.brand
                          : AppColors.grey.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                      border: isToday && !isSelected
                          ? Border.all(
                              color: AppColors.brand, width: 1.5)
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _kDayLabels[i],
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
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
                          opacity: hasCls ? 1 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? AppColors.white
                                      .withValues(alpha: 0.8)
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
            child: _dayHasClasses(_selectedDayIndex)
                ? ListView.separated(
                    padding:
                        const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    itemCount: _kClasses.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, i) =>
                        _ClassCard(entry: _kClasses[i]),
                  )
                : Center(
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
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Preview toggle control ────────────────────────────────────────────────────

class _PreviewToggle extends StatelessWidget {
  const _PreviewToggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final void Function(bool) onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.grey.withValues(alpha: 0.35),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.grey,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'preview',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: AppColors.greyDark,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 12,
                color: AppColors.greyDark,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            activeColor: AppColors.brand,
          ),
        ],
      ),
    );
  }
}

// ── Class card ───────────────────────────────────────────────────────────────

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.entry});

  final Map<String, dynamic> entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = entry['typeColor'] as Color;
    final isReplacement = entry['isReplacement'] as bool;
    final replacesDate = entry['replacesDate'] as String?;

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
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry['subjectCode'] as String,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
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
                    entry['sessionLabel'] as String,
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
            Row(
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 14,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 4),
                Text(
                  '${entry['startTime']} – ${entry['endTime']}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.person_outline,
                  size: 14,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    [
                      entry['lecturer'] as String,
                      entry['venue'] as String,
                    ].where((s) => s.isNotEmpty).join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (isReplacement) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.award.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  replacesDate != null
                      ? 'Replaces $replacesDate'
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
