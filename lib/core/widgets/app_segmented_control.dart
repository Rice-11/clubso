import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Custom pill segmented control that matches the "Modal sheet — Confirmation" / UI Catalogue rules.
/// Features a full-width tray with inner shadow (via color), and a brand pill
/// that slides under text with no checkmark or icon disruption.
class AppSegmentedControl<T> extends StatefulWidget {
  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.selectedValue,
    required this.onChanged,
  });

  /// Mapping of the underlying values to their display strings
  final Map<T, String> segments;

  /// Currently selected value
  final T selectedValue;

  /// Callback when a segment is selected
  final ValueChanged<T> onChanged;

  @override
  State<AppSegmentedControl<T>> createState() => _AppSegmentedControlState<T>();
}

class _AppSegmentedControlState<T> extends State<AppSegmentedControl<T>> {
  @override
  Widget build(BuildContext context) {
    final entries = widget.segments.entries.toList();
    final n = entries.length;
    final selectedIndex = entries.indexWhere((e) => e.key == widget.selectedValue);
    
    // Fallback if somehow invalid
    final safeSelectedIndex = selectedIndex < 0 ? 0 : selectedIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalW = constraints.maxWidth;
        final segW = totalW / n;
        const inset = 3.0;

        return SizedBox(
          height: 50,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: AppColors.grey, width: 1),
            ),
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  left: safeSelectedIndex * segW + inset,
                  top: inset,
                  bottom: inset,
                  width: segW - inset * 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      borderRadius: BorderRadius.circular(50),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(n, (i) {
                    final active = i == safeSelectedIndex;
                    final entry = entries[i];
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => widget.onChanged(entry.key),
                        behavior: HitTestBehavior.opaque,
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 180),
                            style: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: 14,
                              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                              color: active ? AppColors.white : AppColors.black,
                            ),
                            child: Text(entry.value),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
