/// Participation Distribution Donut Chart.
///
/// Modern hollow ring chart with the grand total rendered in the center.
/// Categories beyond 4 are collapsed into a single "Other" slice to
/// reduce visual noise. Supports hover/touch highlight states.
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Donut chart showing event category distribution with centered total.
class ParticipationPieChart extends StatefulWidget {
  /// Map of category name → event count.
  final Map<String, int> distribution;

  /// Optional all-time total used to clarify scoped counting.
  final int? allTimeTotal;

  /// Included event statuses for this aggregation.
  final List<String>? includedEventStatuses;

  /// Rolling analytics window in months.
  final int reportingWindowMonths;

  const ParticipationPieChart({
    super.key,
    required this.distribution,
    this.allTimeTotal,
    this.includedEventStatuses,
    this.reportingWindowMonths = 6,
  });

  @override
  State<ParticipationPieChart> createState() => _ParticipationPieChartState();
}

class _ParticipationPieChartState extends State<ParticipationPieChart> {
  int? _touchedIndex;

  static const _colors = [
    AppColors.brand,
    AppColors.info,
    AppColors.warning,
    AppColors.success,
    AppColors.danger,
    AppColors.award,
    AppColors.brandDark,
    AppColors.greyDark,
  ];

  // Group entries beyond 4 into "Other" to reduce chart noise.
  static const _maxSlices = 4;

  List<MapEntry<String, int>> _consolidate(List<MapEntry<String, int>> sorted) {
    if (sorted.length <= _maxSlices) return sorted;
    final top = sorted.take(_maxSlices).toList();
    final otherTotal = sorted
        .skip(_maxSlices)
        .fold<int>(0, (sum, e) => sum + e.value);
    return [...top, MapEntry('Other', otherTotal)];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.distribution.isEmpty) {
      return _buildEmpty(context);
    }

    final total = widget.distribution.values.fold<int>(0, (a, b) => a + b);
    final statusScope =
        widget.includedEventStatuses == null ||
            widget.includedEventStatuses!.isEmpty
        ? 'approved/published/completed'
        : widget.includedEventStatuses!.join('/');
    final sorted = widget.distribution.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final entries = _consolidate(sorted);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Participation Distribution',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '$total $statusScope events',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          if (widget.allTimeTotal != null) ...[
            const SizedBox(height: 2),
            Text(
              widget.allTimeTotal! > total
                  ? '$total in last ${widget.reportingWindowMonths} months · ${widget.allTimeTotal} all-time'
                  : '$total in last ${widget.reportingWindowMonths} months',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
          const SizedBox(height: 20),

          // Donut + Legend row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Donut ring with center total overlay
              SizedBox(
                width: 180,
                height: 180,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 62,
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            setState(() {
                              if (!event.isInterestedForInteractions ||
                                  response?.touchedSection == null) {
                                _touchedIndex = null;
                                return;
                              }
                              _touchedIndex =
                                  response!.touchedSection!.touchedSectionIndex;
                            });
                          },
                        ),
                        sections: entries.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final data = entry.value;
                          final isTouched = idx == _touchedIndex;
                          return PieChartSectionData(
                            value: data.value.toDouble(),
                            color: _colors[idx % _colors.length],
                            radius: isTouched ? 38 : 32,
                            title: '',
                            borderSide: isTouched
                                ? BorderSide(
                                    color: _colors[idx % _colors.length]
                                        .withValues(alpha: 0.55),
                                    width: 2,
                                  )
                                : const BorderSide(
                                    color: Colors.transparent,
                                    width: 0,
                                  ),
                          );
                        }).toList(),
                      ),
                    ),
                    // Grand total in the center hole
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$total',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          'events',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 20),

              // Legend column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: entries.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final data = entry.value;
                    final pct = total > 0
                        ? (data.value / total * 100).round()
                        : 0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _colors[idx % _colors.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              data.key,
                              style: const TextStyle(fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '$pct%',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        children: [
          Text(
            'Participation Distribution',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 32),
          Icon(Icons.donut_large_rounded, size: 48, color: AppColors.greyDark),
          const SizedBox(height: 8),
          Text(
            'No event data yet',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
