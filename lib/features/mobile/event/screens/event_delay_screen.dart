library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/providers.dart';

// ── State ─────────────────────────────────────────────────────────────────────

class _DelayState {
  const _DelayState({
    this.isCustom = false,
    this.presetMinutes = 30,
    this.customDays = 0,
    this.customHours = 1,
    this.customMinutes = 0,
  });

  final bool isCustom;
  final int presetMinutes;
  final int customDays;
  final int customHours;
  final int customMinutes;

  int get totalMinutes =>
      isCustom ? customDays * 1440 + customHours * 60 + customMinutes : presetMinutes;

  _DelayState copyWith({
    bool? isCustom,
    int? presetMinutes,
    int? customDays,
    int? customHours,
    int? customMinutes,
  }) =>
      _DelayState(
        isCustom: isCustom ?? this.isCustom,
        presetMinutes: presetMinutes ?? this.presetMinutes,
        customDays: customDays ?? this.customDays,
        customHours: customHours ?? this.customHours,
        customMinutes: customMinutes ?? this.customMinutes,
      );
}

final _delayProvider =
    NotifierProvider.autoDispose<_DelayNotifier, _DelayState>(
        _DelayNotifier.new);

class _DelayNotifier extends Notifier<_DelayState> {
  @override
  _DelayState build() => const _DelayState();

  void selectPreset(int minutes) =>
      state = state.copyWith(isCustom: false, presetMinutes: minutes);

  void selectCustom() => state = state.copyWith(isCustom: true);

  void stepDays(int delta) => state = state.copyWith(
        customDays: (state.customDays + delta).clamp(0, 30),
      );

  void stepHours(int delta) => state = state.copyWith(
        customHours: (state.customHours + delta).clamp(0, 23),
      );

  void stepMinutes(int delta) => state = state.copyWith(
        customMinutes: (state.customMinutes + delta).clamp(0, 55),
      );
}

// ── Radio chip (design system — info blue border on select) ───────────────────

class _RadioChip extends StatelessWidget {
  const _RadioChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const _kDuration = Duration(milliseconds: 220);
  static const _kFontFamily = 'PretendardVariable';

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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: border, width: 1.5),
            ),
            child: Stack(
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: [FontVariation('wght', 600)],
                    fontSize: 13,
                    color: Colors.transparent,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: [FontVariation('wght', weight)],
                    fontSize: 13,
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

// ── Stepper widget ────────────────────────────────────────────────────────────

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
    this.canDecrement = true,
    this.canIncrement = true,
  });

  final String label;
  final int value;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final bool canDecrement;
  final bool canIncrement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppColors.greyDark,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepButton(
              icon: Icons.remove,
              onTap: canDecrement ? onDecrement : null,
            ),
            SizedBox(
              width: 34,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.black,
                ),
              ),
            ),
            _StepButton(
              icon: Icons.add,
              onTap: canIncrement ? onIncrement : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, this.onTap, this.size = 28});

  final IconData icon;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: enabled ? AppColors.grey : AppColors.grey.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? AppColors.black : AppColors.grey,
        ),
      ),
    );
  }
}

// ── Screen ────────────────────────────────────────────────────────────────────

class EventDelayScreen extends ConsumerStatefulWidget {
  const EventDelayScreen({super.key, required this.eventId, this.clubId = ''});

  final String eventId;
  final String clubId;

  @override
  ConsumerState<EventDelayScreen> createState() => _EventDelayScreenState();
}

class _EventDelayScreenState extends ConsumerState<EventDelayScreen> {
  final _reasonController = TextEditingController();

  static const _presets = [
    (label: '15 min', minutes: 15),
    (label: '30 min', minutes: 30),
    (label: '45 min', minutes: 45),
    (label: '1 hour', minutes: 60),
    (label: '2 hours', minutes: 120),
    (label: '3 hours', minutes: 180),
    (label: '1 day', minutes: 1440),
    (label: '1 week', minutes: 10080),
  ];

  String _formatDelay(int mins) {
    final days = mins ~/ 1440;
    final hours = (mins % 1440) ~/ 60;
    final minutes = mins % 60;
    final parts = <String>[];
    if (days > 0) parts.add('$days day${days == 1 ? '' : 's'}');
    if (hours > 0) parts.add('$hours hour${hours == 1 ? '' : 's'}');
    if (minutes > 0) parts.add('$minutes min');
    return parts.isEmpty ? '0 min' : parts.join(' ');
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final delay = ref.read(_delayProvider);
    final totalMinutes = delay.totalMinutes;

    if (totalMinutes <= 0) {
      AppToast.showError(context, 'Please select a delay duration.');
      return;
    }

    final ok = await ref
        .read(eventActionProvider.notifier)
        .delay(
          eventId: widget.eventId,
          clubId: widget.clubId,
          delayMinutes: totalMinutes,
          reason: _reasonController.text.trim().isEmpty
              ? null
              : _reasonController.text.trim(),
        );

    if (ok && mounted) {
      AppToast.showSuccess(
        context,
        'Delay requested: ${_formatDelay(totalMinutes)}. Registrants have been notified.',
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final actionState = ref.watch(eventActionProvider);
    final delay = ref.watch(_delayProvider);
    final notifier = ref.read(_delayProvider.notifier);
    final theme = Theme.of(context);

    ref.listen(eventActionProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Delay Event')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Delay duration label ──────────────────────────────────────
            Text(
              'Delay Duration',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // ── Preset chips + Custom chip ────────────────────────────────
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._presets.map((p) => _RadioChip(
                      label: p.label,
                      selected: !delay.isCustom && delay.presetMinutes == p.minutes,
                      onTap: () => notifier.selectPreset(p.minutes),
                    )),
                _RadioChip(
                  label: 'Custom',
                  selected: delay.isCustom,
                  onTap: notifier.selectCustom,
                ),
              ],
            ),

            // ── Custom stepper (animated in/out) ─────────────────────────
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              child: delay.isCustom
                  ? Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16, horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.info.withValues(alpha: 0.25),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _Stepper(
                              label: 'Days',
                              value: delay.customDays,
                              canDecrement: delay.customDays > 0,
                              canIncrement: delay.customDays < 30,
                              onDecrement: () => notifier.stepDays(-1),
                              onIncrement: () => notifier.stepDays(1),
                            ),
                            const _StepperDivider(),
                            _Stepper(
                              label: 'Hours',
                              value: delay.customHours,
                              canDecrement: delay.customHours > 0,
                              canIncrement: delay.customHours < 23,
                              onDecrement: () => notifier.stepHours(-1),
                              onIncrement: () => notifier.stepHours(1),
                            ),
                            const _StepperDivider(),
                            _Stepper(
                              label: 'Minutes',
                              value: delay.customMinutes,
                              canDecrement: delay.customMinutes > 0,
                              canIncrement: delay.customMinutes < 55,
                              onDecrement: () => notifier.stepMinutes(-5),
                              onIncrement: () => notifier.stepMinutes(5),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 24),

            // ── Reason ────────────────────────────────────────────────────
            Text(
              'Reason (optional)',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'e.g. Speaker running late',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Info banner ───────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.info.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.info,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'All registered attendees will be notified of the delay.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.info,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),

            // ── Submit ────────────────────────────────────────────────────
            AppFilledButton(
              onPressed: actionState.isLoading ? null : _submit,
              backgroundColor: AppColors.warning,
              foregroundColor: AppColors.black,
              child: const Text('Delay Event & Notify'),
            ),
          ],
        ),
      ),
    );
  }

}

class _StepperDivider extends StatelessWidget {
  const _StepperDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        ':',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w300,
          color: AppColors.grey,
        ),
      ),
    );
  }
}
