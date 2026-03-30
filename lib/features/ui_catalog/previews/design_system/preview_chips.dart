import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import 'ds_helpers.dart';

// ── Shared constants ──────────────────────────────────────────────────────────

const _kFontFamily = 'PretendardVariable';
const _kFontSize = 13.0;
const _kRadius = BorderRadius.all(Radius.circular(8));
const _kPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 6);
const _kDuration = Duration(milliseconds: 220);

// ─────────────────────────────────────────────────────────────────────────────
// Custom filter chip — no Flutter chip widget, no ripple, variable font weight
// ─────────────────────────────────────────────────────────────────────────────

class _FChip extends StatelessWidget {
  const _FChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.dark = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1.0 : 0.0),
        duration: _kDuration,
        builder: (context, t, _) {
          final borderColor = dark
              ? Color.lerp(
                  AppColors.greyDark.withValues(alpha: 0.6),
                  AppColors.brand,
                  t,
                )!
              : Color.lerp(AppColors.grey, AppColors.brand, t)!;

          final activeColor =
              dark ? AppColors.brand : AppColors.brandDark;
          final inactiveColor =
              dark ? AppColors.white : AppColors.black;
          final textColor = Color.lerp(inactiveColor, activeColor, t)!;

          // Font weight: 400 → 600 via variable font axis.
          final weight = 400.0 + 200.0 * t;

          return Container(
            padding: _kPadding,
            decoration: BoxDecoration(
              color: dark ? Colors.transparent : AppColors.white,
              borderRadius: _kRadius,
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Stack(
              children: [
                // Ghost at w600 — reserves the maximum width so the
                // container never resizes during the weight transition.
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: const [FontVariation('wght', 600)],
                    fontSize: _kFontSize,
                    color: Colors.transparent,
                  ),
                ),
                // Animated text — weight and colour both tween.
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: [FontVariation('wght', weight)],
                    fontSize: _kFontSize,
                    color: textColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Scrollable chip bar item — no border, grey fill → brand fill (CategoryChipBar)
// ─────────────────────────────────────────────────────────────────────────────

class _ChipBarItem extends StatelessWidget {
  const _ChipBarItem({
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
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1.0 : 0.0),
        duration: _kDuration,
        builder: (context, t, _) {
          final border = Color.lerp(AppColors.grey, AppColors.brand, t)!;
          final textColor =
              Color.lerp(AppColors.black, AppColors.brandDark, t)!;
          final weight = 400.0 + 200.0 * t;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border, width: 1.5),
            ),
            child: Stack(
              children: [
                Text(label,
                    style: TextStyle(
                      fontFamily: _kFontFamily,
                      fontVariations: const [FontVariation('wght', 600)],
                      fontSize: _kFontSize,
                      color: Colors.transparent,
                    )),
                Text(label,
                    style: TextStyle(
                      fontFamily: _kFontFamily,
                      fontVariations: [FontVariation('wght', weight)],
                      fontSize: _kFontSize,
                      color: textColor,
                    )),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Radio chip — info blue border on select (event delay / post type)
// ─────────────────────────────────────────────────────────────────────────────

class _RadioChip extends StatelessWidget {
  const _RadioChip({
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
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1.0 : 0.0),
        duration: _kDuration,
        builder: (context, t, _) {
          final border = Color.lerp(AppColors.grey, AppColors.info, t)!;
          final textColor = Color.lerp(AppColors.black, AppColors.info, t)!;
          final weight = 400.0 + 200.0 * t;

          return Container(
            padding: _kPadding,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: _kRadius,
              border: Border.all(color: border, width: 1.5),
            ),
            child: Stack(
              children: [
                Text(label,
                    style: TextStyle(
                      fontFamily: _kFontFamily,
                      fontVariations: const [FontVariation('wght', 600)],
                      fontSize: _kFontSize,
                      color: Colors.transparent,
                    )),
                Text(label,
                    style: TextStyle(
                      fontFamily: _kFontFamily,
                      fontVariations: [FontVariation('wght', weight)],
                      fontSize: _kFontSize,
                      color: textColor,
                    )),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Selection chip — white bg + border upgrade (registration interests pattern)
// ─────────────────────────────────────────────────────────────────────────────

class _SChip extends StatelessWidget {
  const _SChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const _fontSize = 14.5;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1.0 : 0.0),
        duration: _kDuration,
        builder: (context, t, _) {
          final border = Color.lerp(AppColors.grey, AppColors.brand, t)!;
          final activeColor = AppColors.brandDark;
          final inactiveColor = AppColors.black;
          final textColor = Color.lerp(inactiveColor, activeColor, t)!;
          final weight = 400.0 + 200.0 * t;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border, width: 1.5),
            ),
            child: Stack(
              children: [
                // Ghost — locks width to bold measurement.
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: const [FontVariation('wght', 600)],
                    fontSize: _fontSize,
                    color: Colors.transparent,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: [FontVariation('wght', weight)],
                    fontSize: _fontSize,
                    color: textColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class PreviewChips extends StatefulWidget {
  const PreviewChips({super.key});

  @override
  State<PreviewChips> createState() => _PreviewChipsState();
}

class _PreviewChipsState extends State<PreviewChips> {
  static const _kCategories = [
    'Sports',
    'Arts & Culture',
    'Technology',
    'Music',
    'Debate',
  ];

  static const _kInterests = [
    'Sports & Fitness',
    'Arts & Culture',
    'Technology',
    'Music',
    'Photography',
    'Gaming',
    'Volunteering',
    'Dance',
  ];

  static const _kChipBarCategories = [
    'All',
    'Sports',
    'Arts & Culture',
    'Technology',
    'Music',
    'Volunteering',
    'Gaming',
  ];

  static const _kPresets = ['15 min', '30 min', '45 min', '60 min'];

  final Set<String> _selected = {'Arts & Culture', 'Music'};
  final Set<String> _selectedInterests = {'Technology', 'Music'};
  String _chipBarSelected = 'All';
  String _radioSelected = '30 min';

  void _toggle(String label) => setState(
        () => _selected.contains(label)
            ? _selected.remove(label)
            : _selected.add(label),
      );

  // ── Action chip ───────────────────────────────────────────────────────────

  Widget _actionChip({
    required String label,
    IconData? icon,
    bool brand = false,
  }) {
    final fg = brand ? AppColors.brandDark : AppColors.black;
    final bg = brand ? AppColors.brandLight : AppColors.white;
    final border = brand ? AppColors.brand : AppColors.grey;

    return GestureDetector(
      onTap: () => AppToast.showInfo(context, label),
      child: Container(
        padding: _kPadding,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: _kRadius,
          border: Border.all(color: border, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: _kFontFamily,
                fontVariations: const [FontVariation('wght', 500)],
                fontSize: _kFontSize,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: dsAppBar('Chips & Tags'),
      backgroundColor: AppColors.white,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Section 1: Filter Chips ─────────────────────────────────────
          const DsSection(
            'Filter Chips',
            rules: [
              'Tap to toggle — shared state across light/dark surfaces',
              'Unselected: white bg · grey border 1.5px · black label w400',
              'Selected: white bg (unchanged) · brand border 1.5px · brandDark label w600',
              'Weight morphs via PretendardVariable FontVariation(wght) — no layout shift',
              'No ripple — GestureDetector only',
            ],
          ),
          DsLightSurface(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _kCategories
                  .map((l) => _FChip(
                        label: l,
                        selected: _selected.contains(l),
                        onTap: () => _toggle(l),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),
          DsDarkSurface(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _kCategories
                  .map((l) => _FChip(
                        label: l,
                        selected: _selected.contains(l),
                        onTap: () => _toggle(l),
                        dark: true,
                      ))
                  .toList(),
            ),
          ),

          // ── Section 2: Scrollable Chip Bar ─────────────────────────────
          const DsSection(
            'Scrollable Chip Bar',
            rules: [
              'Horizontal ListView · single-select (radio) · height 48',
              'Unselected: white bg · grey border 1.5px · black label w400',
              'Selected: white bg (unchanged) · brand border 1.5px · brandDark label w600',
              'Same border-upgrade principle as filter chips — radius 20 for the bar context',
              'Used in club discovery for category filtering',
            ],
          ),
          DsLightSurface(
            child: SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.zero,
                itemCount: _kChipBarCategories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final cat = _kChipBarCategories[i];
                  return _ChipBarItem(
                    label: cat,
                    selected: _chipBarSelected == cat,
                    onTap: () => setState(() => _chipBarSelected = cat),
                  );
                },
              ),
            ),
          ),

          // ── Section 3: Radio Chip Group ─────────────────────────────────
          const DsSection(
            'Radio Chip Group',
            rules: [
              'Wrap layout · single-select (selecting one clears the others)',
              'Unselected: white bg · grey border 1.5px · black label w400',
              'Selected: white bg (unchanged) · info (#658BD6) border 1.5px · info label w600',
              'Used in event delay presets (15 / 30 / 45 / 60 min) and post type selector',
            ],
          ),
          DsLightSurface(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _kPresets
                  .map((p) => _RadioChip(
                        label: p,
                        selected: _radioSelected == p,
                        onTap: () => setState(() => _radioSelected = p),
                      ))
                  .toList(),
            ),
          ),

          // ── Section 5: Action Chips ─────────────────────────────────────
          const DsSection(
            'Action Chips',
            rules: [
              'Tap fires the action — shows a toast confirming the tap',
              'Neutral (grey border): general one-tap actions',
              'Brand (green tint): suggestion chips — used in AI assistant',
              'Never use InputChip',
            ],
          ),
          DsLightSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _actionChip(label: 'View all'),
                    _actionChip(label: 'See members'),
                    _actionChip(label: 'Join', icon: Icons.add),
                    _actionChip(label: 'Share', icon: Icons.share_outlined),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _actionChip(label: 'Find clubs near me', brand: true),
                    _actionChip(label: 'Upcoming events', brand: true),
                    _actionChip(label: 'My applications', brand: true),
                  ],
                ),
              ],
            ),
          ),

          // ── Section 3: Selection Chips (filled on select) ──────────────
          const DsSection(
            'Selection Chips',
            rules: [
              'Used for multi-select: registration interests, profile skills',
              'Unselected: white bg · grey border 1.5px · black label w400',
              'Selected: white bg (unchanged) · brand border 1.5px · brandDark label w600',
              'Same border-only upgrade as filter chip — radius 20, font 14.5sp',
            ],
          ),
          DsLightSurface(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _kInterests
                  .map((l) => _SChip(
                        label: l,
                        selected: _selectedInterests.contains(l),
                        onTap: () => setState(() =>
                            _selectedInterests.contains(l)
                                ? _selectedInterests.remove(l)
                                : _selectedInterests.add(l)),
                      ))
                  .toList(),
            ),
          ),

          // ── Section 4: Count Badge ──────────────────────────────────────
          const DsSection(
            'Count Badge',
            rules: [
              'Flutter Badge widget — wraps any icon',
              'isLabelVisible: count > 0 — badge hides when count is zero',
              'Label: count > 99 shows "99+" — capped to avoid overflow',
              'Background: AppColors.danger · text w700 10sp',
              'Icon changes to *_active variant when count > 0',
            ],
          ),
          const DsLightSurface(child: _BadgeDemo()),

          // ── Section 5: Status Tags ─────────────────────────────────────
          const DsSection(
            'Status Tags',
            rules: [
              'Read-only — no onPressed',
              'Semantic colors: approved=success · pending=warning · rejected=danger · active=info',
              'Container with borderRadius:50 (full pill), NOT a chip widget',
              '18% opacity fill · full-opacity border 1px · full-opacity label',
            ],
          ),
          DsLightSurface(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StatusTag('Approved', AppColors.success),
                _StatusTag('Pending', AppColors.warning),
                _StatusTag('Rejected', AppColors.danger),
                _StatusTag('Active', AppColors.info),
                _StatusTag('Completed', AppColors.greyDark),
                _StatusTag('Cancelled', AppColors.danger),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _StatusTag extends StatelessWidget {
  const _StatusTag(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: _kFontFamily,
          fontVariations: const [FontVariation('wght', 600)],
          fontSize: 12,
          color: color,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _BadgeDemo extends StatefulWidget {
  const _BadgeDemo();

  @override
  State<_BadgeDemo> createState() => _BadgeDemoState();
}

class _BadgeDemoState extends State<_BadgeDemo> {
  int _count = 3;

  void _add() => setState(() => _count = (_count + 1).clamp(0, 999));
  void _remove() => setState(() => _count = (_count - 1).clamp(0, 999));
  void _clear() => setState(() => _count = 0);

  @override
  Widget build(BuildContext context) {
    final hasCount = _count > 0;
    final label = _count > 99 ? '99+' : '$_count';

    return Column(
      children: [
        // Live badge
        Badge(
          isLabelVisible: hasCount,
          label: Text(
            label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
          ),
          backgroundColor: AppColors.danger,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              hasCount
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_outlined,
              key: ValueKey(hasCount),
              color: hasCount ? AppColors.danger : AppColors.greyDark,
              size: 32,
            ),
          ),
        ),
        const SizedBox(height: 20),
        // Count label
        Text(
          hasCount ? '$_count notification${_count == 1 ? '' : 's'}' : 'No notifications',
          style: TextStyle(
            fontFamily: _kFontFamily,
            fontVariations: const [FontVariation('wght', 500)],
            fontSize: 12,
            color: AppColors.greyDark,
          ),
        ),
        const SizedBox(height: 16),
        // Controls
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _CountButton(
              icon: Icons.remove,
              onTap: _count > 0 ? _remove : null,
            ),
            const SizedBox(width: 12),
            _CountButton(
              label: 'Clear',
              onTap: _count > 0 ? _clear : null,
            ),
            const SizedBox(width: 12),
            _CountButton(
              icon: Icons.add,
              onTap: _add,
            ),
          ],
        ),
      ],
    );
  }
}

class _CountButton extends StatelessWidget {
  const _CountButton({this.icon, this.label, this.onTap});

  final IconData? icon;
  final String? label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: enabled ? AppColors.white : AppColors.grey.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: enabled ? AppColors.grey : AppColors.grey.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: icon != null
            ? Icon(icon, size: 16,
                color: enabled ? AppColors.black : AppColors.greyDark)
            : Text(
                label!,
                style: TextStyle(
                  fontFamily: _kFontFamily,
                  fontVariations: const [FontVariation('wght', 500)],
                  fontSize: 12,
                  color: enabled ? AppColors.black : AppColors.greyDark,
                ),
              ),
      ),
    );
  }
}
