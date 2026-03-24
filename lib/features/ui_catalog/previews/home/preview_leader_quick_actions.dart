/// Static preview of [LeaderQuickActionsPage].
///
/// Scroll-wheel menu with progressive text sizing — leader management shortcuts.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewLeaderQuickActions extends StatefulWidget {
  const PreviewLeaderQuickActions({super.key});

  @override
  State<PreviewLeaderQuickActions> createState() =>
      _PreviewLeaderQuickActionsState();
}

class _PreviewLeaderQuickActionsState extends State<PreviewLeaderQuickActions> {
  static const _actions = [
    'Create Events',
    'Manage Events',
    'View Members',
    'View Applications',
    'Manage Club',
    'Scan QR Code',
  ];

  int _selectedIndex = 2;
  late final FixedExtentScrollController _wheelController;

  @override
  void initState() {
    super.initState();
    _wheelController = FixedExtentScrollController(initialItem: _selectedIndex);
  }

  @override
  void dispose() {
    _wheelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFEFEFA),
      appBar: AppBar(
        title: const Text('Leader Quick Actions'),
        backgroundColor: const Color(0xFFFEFEFA),
      ),
      body: SafeArea(
        child: ListWheelScrollView.useDelegate(
          controller: _wheelController,
          itemExtent: 72,
          perspective: 0.006,
          diameterRatio: 1.5,
          physics: const FixedExtentScrollPhysics(),
          onSelectedItemChanged: (i) => setState(() => _selectedIndex = i),
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: _actions.length,
            builder: (context, index) {
              final distance = (index - _selectedIndex).abs();

              final fontSize = switch (distance) {
                0 => 32.0,
                1 => 24.0,
                2 => 18.0,
                _ => 14.0,
              };
              final fontWeight = switch (distance) {
                0 => FontWeight.w700,
                1 => FontWeight.w500,
                2 => FontWeight.w300,
                _ => FontWeight.w200,
              };
              final color = switch (distance) {
                0 => AppColors.black,
                1 => AppColors.black.withValues(alpha: 0.45),
                2 => AppColors.greyDark.withValues(alpha: 0.25),
                _ => AppColors.greyDark.withValues(alpha: 0.12),
              };

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _actions[index],
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: fontSize,
                      fontWeight: fontWeight,
                      color: color,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
