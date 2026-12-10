/// Top-of-screen toast banner that stacks new messages and resets the timer for duplicates.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Height of one toast row (about 46 px pill plus 10 px gap).
const double _kSlotHeight = 56.0;

class _ActiveEntry {
  _ActiveEntry({required this.bumpNotifier, required this.indexNotifier});
  // Incrementing resets the auto-hide timer.
  final ValueNotifier<int> bumpNotifier;
  // Stack position where 0 is the top.
  final ValueNotifier<int> indexNotifier;
}

abstract class AppToast {
  static final Map<String, _ActiveEntry> _entries = {};

  static const Duration _baseDuration = Duration(milliseconds: 3500);
  static const Duration _maxDuration  = Duration(milliseconds: 3500);

  static void showError(BuildContext context, String message) =>
      _insert(context, message, AppColors.danger, Icons.error_outline);

  static void showSuccess(BuildContext context, String message) =>
      _insert(context, message, AppColors.success, Icons.check_circle_outline);

  static void showInfo(BuildContext context, String message) =>
      _insert(context, message, AppColors.info, Icons.info_outline);

  static void _insert(
    BuildContext context,
    String message,
    Color color,
    IconData icon,
  ) {
    // Reset the timer if the same message is already showing.
    if (_entries.containsKey(message)) {
      _entries[message]!.bumpNotifier.value++;
      return;
    }

    // Push older toasts down so the newest one sits at the top.
    for (final e in _entries.values) {
      e.indexNotifier.value++;
    }

    final overlay   = Overlay.of(context, rootOverlay: true);
    final bumpIdx   = ValueNotifier<int>(0);
    final stackIdx  = ValueNotifier<int>(0);
    final active    = _ActiveEntry(bumpNotifier: bumpIdx, indexNotifier: stackIdx);
    late OverlayEntry overlayEntry;

    void onDone() {
      if (overlayEntry.mounted) overlayEntry.remove();
      final removedAt = stackIdx.value;
      _entries.remove(message);
      // Move lower toasts up to fill the closed gap.
      for (final e in _entries.values) {
        if (e.indexNotifier.value > removedAt) {
          e.indexNotifier.value--;
        }
      }
    }

    overlayEntry = OverlayEntry(
      builder: (ctx) => ValueListenableBuilder<int>(
        valueListenable: stackIdx,
        builder: (context, index, _) => AnimatedPositioned(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          top: MediaQuery.paddingOf(context).top + 12 + index * _kSlotHeight,
          left: 24,
          right: 24,
          child: _ToastWidget(
            message: message,
            color: color,
            icon: icon,
            bumpNotifier: bumpIdx,
            baseDuration: _baseDuration,
            maxDuration: _maxDuration,
            onDone: onDone,
          ),
        ),
      ),
    );

    _entries[message] = active;
    overlay.insert(overlayEntry);
  }
}

class _ToastWidget extends StatefulWidget {
  const _ToastWidget({
    required this.message,
    required this.color,
    required this.icon,
    required this.bumpNotifier,
    required this.baseDuration,
    required this.maxDuration,
    required this.onDone,
  });

  final String        message;
  final Color         color;
  final IconData      icon;
  final ValueNotifier<int> bumpNotifier;
  final Duration      baseDuration;
  final Duration      maxDuration;
  final VoidCallback  onDone;

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;
  Timer? _holdTimer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 240),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -1.6),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);

    _ctrl.forward().then((_) {
      if (mounted) _scheduleExit(widget.baseDuration);
    });
    widget.bumpNotifier.addListener(_onBump);
  }

  void _scheduleExit(Duration after) {
    _holdTimer?.cancel();
    _holdTimer = Timer(after, () async {
      if (!mounted) return;
      await _ctrl.reverse();
      if (mounted) widget.onDone();
    });
  }

  void _onBump() {
    if (!mounted) return;
    _scheduleExit(widget.maxDuration);
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    widget.bumpNotifier.removeListener(_onBump);
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (!mounted || _ctrl.isDismissed) return;
    _holdTimer?.cancel();
    await _ctrl.reverse();
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Material(
          color: Colors.transparent,
          child: GestureDetector(
            onTap: _dismiss,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(100),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(widget.icon, color: Colors.white, size: 17),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
