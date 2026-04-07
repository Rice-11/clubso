library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/providers.dart';
import '../widgets/venue_picker_sheet.dart';

// ── Delay state ───────────────────────────────────────────────────────────────

class _DelayState {
  const _DelayState({
    this.days = 0,
    this.hours = 0,
    this.minutes = 0,
    this.snapped = false,
  });

  final int days;
  final int hours;
  final int minutes;
  /// True when the most recent step was auto-corrected to fit the 10:00–18:00
  /// operating window. Used to trigger a one-shot info toast in the UI.
  final bool snapped;

  int get totalMinutes => days * 1440 + hours * 60 + minutes;

  _DelayState copyWith({
    int? days,
    int? hours,
    int? minutes,
    bool? snapped,
  }) =>
      _DelayState(
        days: days ?? this.days,
        hours: hours ?? this.hours,
        minutes: minutes ?? this.minutes,
        snapped: snapped ?? this.snapped,
      );
}

final _delayProvider =
    NotifierProvider.autoDispose<_DelayNotifier, _DelayState>(
        _DelayNotifier.new);

class _DelayNotifier extends Notifier<_DelayState> {
  DateTime? _originalStart;
  int _eventDurationMinutes = 0;

  @override
  _DelayState build() => const _DelayState();

  /// Called once when the event detail loads so the notifier knows the
  /// venue operating window constraints (10:00–18:00).
  void init(DateTime originalStart, int eventDurationMinutes) {
    _originalStart = originalStart;
    _eventDurationMinutes = eventDurationMinutes;
  }

  /// Returns a snapped state if [s] would place the event outside the
  /// 10:00–18:00 operating window.
  ///
  /// - End past 18:00  → snap start to 10:00 AM **next** day
  /// - Start before 10:00 (overnight crossover) → snap to 10:00 AM **same** day
  _DelayState _snapIfNeeded(_DelayState s) {
    final orig = _originalStart;
    if (orig == null || _eventDurationMinutes <= 0) {
      return s.copyWith(snapped: false);
    }

    final newStart = orig.add(Duration(minutes: s.totalMinutes));
    final startMins = newStart.hour * 60 + newStart.minute;
    final endMins = startMins + _eventDurationMinutes;

    DateTime? snapDate;

    if (startMins < 10 * 60) {
      // Overnight crossover — snap to 10:00 AM same day
      snapDate = DateTime(newStart.year, newStart.month, newStart.day, 10, 0);
    } else if (endMins > 18 * 60) {
      // Runs past 6 PM — snap to 10:00 AM next day
      snapDate = DateTime(newStart.year, newStart.month, newStart.day, 10, 0)
          .add(const Duration(days: 1));
    }

    if (snapDate == null) return s.copyWith(snapped: false);

    final snapTotalMins = snapDate.difference(orig).inMinutes;
    if (snapTotalMins <= 0) return s.copyWith(snapped: false);

    final snapDays = snapTotalMins ~/ 1440;
    if (snapDays > 30) {
      // Snap target exceeds the 30-day ceiling.
      // Pin to the latest valid slot on day 30 instead of letting an
      // out-of-window time through.
      final origMins = orig.hour * 60 + orig.minute;
      final maxDelayMins = 18 * 60 - origMins - _eventDurationMinutes;
      if (maxDelayMins <= 0) {
        // Event fills the full 10–18 window; only 30d 0h 0m is valid.
        return const _DelayState(days: 30, hours: 0, minutes: 0, snapped: true);
      }
      return _DelayState(
        days: 30,
        hours: maxDelayMins ~/ 60,
        minutes: (maxDelayMins % 60) ~/ 15 * 15, // floor to nearest 15-min step
        snapped: true,
      );
    }

    return _DelayState(
      days: snapDays,
      hours: (snapTotalMins % 1440) ~/ 60,
      minutes: snapTotalMins % 60,
      snapped: true,
    );
  }

  void stepDays(int delta) {
    final s = state.copyWith(days: (state.days + delta).clamp(0, 30));
    state = _snapIfNeeded(s);
  }

  void stepHours(int delta) {
    var h = state.hours + delta;
    var d = state.days;

    if (h >= 24) {
      h = 0;
      d = (d + 1).clamp(0, 30);
    } else if (h < 0) {
      if (d > 0) {
        h = 23;
        d -= 1;
      } else {
        h = 0;
      }
    }

    state = _snapIfNeeded(state.copyWith(days: d, hours: h));
  }

  void stepMinutes(int delta) {
    var m = state.minutes + delta;
    var h = state.hours;
    var d = state.days;

    if (m >= 60) {
      m = 0;
      h = (h + 1).clamp(0, 23);
    } else if (m < 0) {
      if (h > 0) {
        m = 45;
        h -= 1;
      } else if (d > 0) {
        m = 45;
        h = 23;
        d -= 1;
      } else {
        m = 0; // already at zero total, do nothing
      }
    }

    state = _snapIfNeeded(state.copyWith(days: d, hours: h, minutes: m));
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
  const _StepButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 28,
        height: 28,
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

// ── Delay sheet ───────────────────────────────────────────────────────────────

class EventDelaySheet extends ConsumerStatefulWidget {
  const EventDelaySheet({
    super.key,
    required this.eventId,
    this.clubId = '',
    required this.universityId,
  });

  final String eventId;
  final String clubId;
  final String universityId;

  static void show(
    BuildContext context, {
    required String eventId,
    required String clubId,
    required String universityId,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EventDelaySheet(
        eventId: eventId,
        clubId: clubId,
        universityId: universityId,
      ),
    );
  }

  @override
  ConsumerState<EventDelaySheet> createState() => _EventDelaySheetState();
}

class _EventDelaySheetState extends ConsumerState<EventDelaySheet>
    with SingleTickerProviderStateMixin {
  final _reasonController = TextEditingController();
  String? _selectedVenueId;
  String? _selectedVenueName;
  bool _delayInitialized = false;

  late final AnimationController _snapFlashController;
  late final Animation<Color?> _snapFlashColor;

  @override
  void initState() {
    super.initState();
    _snapFlashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..value = 1.0; // start at end (black) — only animate red→black on snap
    _snapFlashColor = ColorTween(
      begin: AppColors.danger,
      end: AppColors.black,
    ).animate(CurvedAnimation(
      parent: _snapFlashController,
      curve: Curves.easeOut,
    ));
  }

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

  String _formatScheduleRange(DateTime start, DateTime end) {
    final sameDay =
        start.year == end.year &&
        start.month == end.month &&
        start.day == end.day;
    if (sameDay) {
      return '${DateFormat('d MMM yyyy').format(start)} · '
          '${DateFormat('HH:mm').format(start)}–${DateFormat('HH:mm').format(end)}';
    }
    return '${DateFormat('d MMM yyyy HH:mm').format(start)} → '
        '${DateFormat('d MMM yyyy HH:mm').format(end)}';
  }

  @override
  void dispose() {
    _snapFlashController.dispose();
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

    final ok = await ref.read(eventActionProvider.notifier).delay(
          eventId: widget.eventId,
          clubId: widget.clubId,
          delayMinutes: totalMinutes,
          reason: _reasonController.text.trim().isEmpty
              ? null
              : _reasonController.text.trim(),
          newVenueId: _selectedVenueId,
        );

    if (ok && mounted) {
      final label = _selectedVenueName != null
          ? 'Delay confirmed. Venue changed to $_selectedVenueName. Registrants notified.'
          : 'Delay of ${_formatDelay(totalMinutes)} confirmed. Registrants notified.';
      AppToast.showSuccess(context, label);
      Navigator.of(context).pop();
    }
  }

  Future<void> _openVenuePicker() async {
    final picked = await VenuePickerSheet.show(
      context,
      universityId: widget.universityId,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedVenueId = picked.id;
        _selectedVenueName = picked.displayName;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final actionState = ref.watch(eventActionProvider);
    final delay = ref.watch(_delayProvider);
    final notifier = ref.read(_delayProvider.notifier);
    final theme = Theme.of(context);
    final event = ref.watch(eventDetailProvider(widget.eventId)).asData?.value;

    // One-time init: give the notifier the original start + duration so it can
    // enforce the 10:00–18:00 venue operating window via snap logic.
    if (event != null && !_delayInitialized) {
      _delayInitialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(_delayProvider.notifier).init(
            event.startTime.toLocal(),
            event.endTime.toLocal()
                .difference(event.startTime.toLocal())
                .inMinutes,
          );
        }
      });
    }

    final delayDuration = Duration(minutes: delay.totalMinutes);
    final currentStart = event?.startTime.toLocal();
    final currentEnd = event?.endTime.toLocal();
    final proposedStart = event?.startTime.toUtc().add(delayDuration).toLocal();
    final proposedEnd = event?.endTime.toUtc().add(delayDuration).toLocal();
    final hasProposedMultiDayWindow = proposedStart != null &&
        proposedEnd != null &&
        !(proposedStart.year == proposedEnd.year &&
            proposedStart.month == proposedEnd.month &&
            proposedStart.day == proposedEnd.day);

    // Flash the proposed date red + show a one-shot info toast the first time
    // a snap fires so users understand why the day counter jumped.
    ref.listen<_DelayState>(_delayProvider, (prev, next) {
      // Flash on every snap so users always see the correction.
      if (next.snapped) {
        _snapFlashController.forward(from: 0.0);
      }
      // Toast only on the first snap transition to avoid repeating it.
      if (next.snapped && !(prev?.snapped ?? false)) {
        AppToast.showInfo(
          context,
          'Venue closes at 6:00 PM — adjusted to next available slot.',
        );
      }
    });

    ref.listen(eventActionProvider, (prev, next) {
      // Fresh conflict: clear any previously chosen venue.
      if (next.hasVenueConflict && !(prev?.hasVenueConflict ?? false)) {
        if (mounted) {
          setState(() {
            _selectedVenueId = null;
            _selectedVenueName = null;
          });
        }
      }
      // Generic errors still surface as a toast.
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    final hasConflict =
        actionState.hasVenueConflict && _selectedVenueId == null;
    final hasNewVenue = _selectedVenueId != null;

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          mainAxisSize: hasConflict ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grey,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Title
            Text(
              'Delay Event',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (currentStart != null &&
                currentEnd != null &&
                proposedStart != null &&
                proposedEnd != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.info.withValues(alpha: 0.28),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current booking',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.info,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _formatScheduleRange(currentStart, currentEnd),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'After this delay',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.info,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _snapFlashColor,
                      builder: (context, _) => Text(
                        _formatScheduleRange(proposedStart, proposedEnd),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: _snapFlashColor.value ?? AppColors.black,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (hasProposedMultiDayWindow) ...[
                      const SizedBox(height: 6),
                      Text(
                        'This is a multi-day booking, so conflict checks cover every day in this range.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Wrap in Flexible only when the conflict card is showing so the
            // sheet stays compact in the normal state.
            Builder(builder: (context) {
              final scrollView = SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Duration label
                    Text(
                      'Delay Duration',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),

                    // Duration stepper
                    Container(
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
                            value: delay.days,
                            canDecrement: delay.days > 0,
                            canIncrement: delay.days < 30,
                            onDecrement: () => notifier.stepDays(-1),
                            onIncrement: () => notifier.stepDays(1),
                          ),
                          const _StepperDivider(),
                          _Stepper(
                            label: 'Hours',
                            value: delay.hours,
                            canDecrement: delay.hours > 0 || delay.days > 0,
                            canIncrement: delay.days < 30,
                            onDecrement: () => notifier.stepHours(-1),
                            onIncrement: () => notifier.stepHours(1),
                          ),
                          const _StepperDivider(),
                          _Stepper(
                            label: 'Minutes',
                            value: delay.minutes,
                            canDecrement: delay.totalMinutes > 0,
                            canIncrement: true,
                            onDecrement: () => notifier.stepMinutes(-15),
                            onIncrement: () => notifier.stepMinutes(15),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Operating-window hint
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 13,
                          color: AppColors.greyDark,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Venue operates 10:00 AM – 6:00 PM. '
                            'Steps that exceed this window automatically '
                            'advance to the next available day at 10:00 AM.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.greyDark,
                              fontSize: 11,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Reason field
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

                    // Info banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.info.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_outlined,
                              color: AppColors.info, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'All registered attendees will be notified of the delay.',
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: AppColors.info),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Bottom action: conflict card OR submit/venue badge
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        child: hasConflict
                            ? _ConflictCard(
                                key: const ValueKey('conflict'),
                                conflictTitles:
                                    actionState.venueConflictTitles,
                                proposedWindow: (proposedStart != null &&
                                        proposedEnd != null)
                                    ? _formatScheduleRange(
                                        proposedStart,
                                        proposedEnd,
                                      )
                                    : null,
                                onChangeVenue: _openVenuePicker,
                                onTryDifferentTime: () {
                                  ref
                                      .read(eventActionProvider.notifier)
                                      .clearConflict();
                                  setState(() {
                                    _selectedVenueId = null;
                                    _selectedVenueName = null;
                                  });
                                },
                              )
                            : Column(
                                key: ValueKey(
                                    hasNewVenue ? 'new_venue' : 'submit'),
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (hasNewVenue) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: AppColors.brand
                                            .withValues(alpha: 0.08),
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.brand
                                              .withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                              Icons.check_circle_outline,
                                              color: AppColors.brand,
                                              size: 18),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'New venue: $_selectedVenueName',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: AppColors.brand,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: _openVenuePicker,
                                            style: TextButton.styleFrom(
                                              foregroundColor: AppColors.brand,
                                              padding: EdgeInsets.zero,
                                              minimumSize: const Size(0, 0),
                                              tapTargetSize: MaterialTapTargetSize
                                                  .shrinkWrap,
                                            ),
                                            child: const Text('Change',
                                                style:
                                                    TextStyle(fontSize: 12)),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  AppFilledButton(
                                    onPressed: actionState.isLoading
                                        ? null
                                        : _submit,
                                    backgroundColor: AppColors.warning,
                                    foregroundColor: AppColors.black,
                                    child:
                                        const Text('Delay Event & Notify'),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              );
              return hasConflict ? Flexible(child: scrollView) : scrollView;
            }),
          ],
        ),
      ),
    );
  }
}

// ── Conflict card ─────────────────────────────────────────────────────────────

class _ConflictCard extends StatelessWidget {
  const _ConflictCard({
    super.key,
    required this.conflictTitles,
    this.proposedWindow,
    required this.onChangeVenue,
    required this.onTryDifferentTime,
  });

  final List<String> conflictTitles;
  final String? proposedWindow;
  final VoidCallback onChangeVenue;
  final VoidCallback onTryDifferentTime;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_busy_outlined,
                  color: AppColors.danger, size: 18),
              const SizedBox(width: 8),
              Text(
                'Venue Already Booked',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'This venue is already booked at the new time:',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: AppColors.danger.withValues(alpha: 0.85)),
          ),
          if (proposedWindow != null) ...[
            const SizedBox(height: 4),
            Text(
              'Requested window: $proposedWindow',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.danger.withValues(alpha: 0.9),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (conflictTitles.isNotEmpty) ...[
            const SizedBox(height: 4),
            ...conflictTitles.map((t) => Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '• $t',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.danger.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )),
          ],
          const SizedBox(height: 14),
          AppFilledButton(
            onPressed: onChangeVenue,
            backgroundColor: AppColors.brand,
            child: const Text('Change Venue & Delay'),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: onTryDifferentTime,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.greyDark,
              ),
              child: const Text('Try a Different Time'),
            ),
          ),
        ],
      ),
    );
  }
}
