/// Static preview of [TimetableScreen].
///
/// Weekly timetable view with day tabs and class cards.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewTimetable extends StatefulWidget {
  const PreviewTimetable({super.key});

  @override
  State<PreviewTimetable> createState() => _PreviewTimetableState();
}

class _PreviewTimetableState extends State<PreviewTimetable> {
  int _selectedDay = 0;
  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Timetable'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'Clear',
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Sync',
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // Semester chip
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '202501 Semester 2',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ),
                Text(
                  'Synced Mar 21',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // Week navigator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () {},
                ),
                Expanded(
                  child: Text(
                    'Mar 17–22, 2025',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () {},
                ),
              ],
            ),
          ),

          // Day tabs
          SizedBox(
            height: 60,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 6,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final isSelected = i == _selectedDay;
                return GestureDetector(
                  onTap: () => setState(() => _selectedDay = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 44,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.brand
                          : AppColors.grey.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _dayLabels[i],
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppColors.white
                                : AppColors.greyDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${17 + i}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isSelected ? AppColors.white : null,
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

          // Class cards
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: const [
                _MockClassCard(
                  code: 'BAIT2073',
                  type: 'Lecture',
                  time: '9:00 AM – 11:00 AM',
                  lecturer: 'Dr. Lee',
                  venue: 'DK7',
                  color: AppColors.brand,
                ),
                SizedBox(height: 10),
                _MockClassCard(
                  code: 'BAIT2193',
                  type: 'Practical',
                  time: '2:00 PM – 4:00 PM',
                  lecturer: 'Ms. Wong',
                  venue: 'Lab 3-02',
                  color: AppColors.award,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MockClassCard extends StatelessWidget {
  const _MockClassCard({
    required this.code,
    required this.type,
    required this.time,
    required this.lecturer,
    required this.venue,
    required this.color,
  });

  final String code;
  final String type;
  final String time;
  final String lecturer;
  final String venue;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: color, width: 4)),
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
                    code,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    type,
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
                Icon(Icons.access_time_rounded,
                    size: 14, color: AppColors.greyDark),
                const SizedBox(width: 4),
                Text(
                  time,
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
                Icon(Icons.person_outline, size: 14, color: AppColors.greyDark),
                const SizedBox(width: 4),
                Text(
                  '$lecturer · $venue',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
