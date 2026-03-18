/// Leader Quick Actions page — scroll-wheel menu revealed by swiping right
/// from the Feed screen. Only visible to club leaders (canManageClub).
///
/// Uses a ListWheelScrollView for a focus-wheel effect: the center item is
/// large and bold, items above/below shrink and fade progressively.
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';

// ── Angle-aware gesture recognizer ───────────────────────────────────────
//
// Waits until the pointer has moved [_decisionPx] logical pixels, then
// decides based on the angle whether to accept (and manually drive the wheel)
// or reject (leaving the PageView's HorizontalDragGestureRecognizer to win).
//
// Accept condition:  |Δy| > |Δx| × tan(15°)  ↔ angle > 15° from horizontal
// Reject condition:  |Δy| ≤ |Δx| × tan(15°)  ↔ angle ≤ 15° from horizontal
//
// Because this recognizer resolves at only 8 px of total movement while
// PageView's recognizer needs 18 px of *horizontal* movement to accept, it
// wins the arena for any gesture that is more than ~15° off horizontal.

class _WheelAngleGuard extends OneSequenceGestureRecognizer {
  _WheelAngleGuard({super.debugOwner});

  GestureDragUpdateCallback? onUpdate;
  GestureDragEndCallback? onEnd;

  static const double _tan15 = 0.2679; // tan(15° × π/180)
  static const double _decisionPx = 8.0;

  Offset _origin = Offset.zero;
  bool? _resolved; // null = pending, true = accepted, false = rejected

  @override
  void addAllowedPointer(PointerDownEvent event) {
    startTrackingPointer(event.pointer, event.transform);
    // Use global (screen) position so that widget translation during a
    // PageView animation does not add spurious horizontal noise to the
    // angle measurement.  event.localPosition shifts every frame as the
    // page slides in/out, making a vertical swipe appear more horizontal
    // than it really is — exactly the "hover" sensitivity problem.
    _origin = event.position;
    _resolved = null;
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      if (_resolved == null) {
        final Offset d = event.position - _origin; // global delta — pure finger movement
        if (d.distance >= _decisionPx) {
          final bool isVertical = d.dy.abs() > d.dx.abs() * _tan15;
          _resolved = isVertical;
          resolve(
            isVertical
                ? GestureDisposition.accepted
                : GestureDisposition.rejected,
          );
        }
      }
      if (_resolved == true) {
        onUpdate?.call(
          DragUpdateDetails(
            sourceTimeStamp: event.timeStamp,
            delta: Offset(0, event.delta.dy),
            primaryDelta: event.delta.dy,
            globalPosition: event.position,
            localPosition: event.localPosition,
          ),
        );
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      if (_resolved == true) {
        onEnd?.call(
          DragEndDetails(primaryVelocity: 0),
        );
      }
      stopTrackingPointer(event.pointer);
      _resolved = null;
    }
  }

  @override
  String get debugDescription => 'wheel_angle_guard';

  @override
  void didStopTrackingLastPointer(int pointer) => _resolved = null;
}

// ── Quick action model ────────────────────────────────────────────────────

/// A single action in the quick management wheel.
class _QuickAction {
  const _QuickAction({required this.label, required this.route});

  final String label;

  /// Either a route name or a callback key.
  final String route;
}

class LeaderQuickActionsPage extends StatefulWidget {
  const LeaderQuickActionsPage({
    super.key,
    required this.clubId,
    this.onVerticalScrollStart,
    this.onVerticalScrollEnd,
  });

  final String clubId;

  /// Called synchronously from the Listener (phase 1) the first time the
  /// gesture direction becomes vertical. The parent should immediately set its
  /// physics lock so the drag recognizer (phase 2) returns 0 offset.
  final VoidCallback? onVerticalScrollStart;

  /// Called on pointer-up, pointer-cancel, and each new pointer-down so the
  /// parent can unlock the physics and cancel any pending snap timer.
  final VoidCallback? onVerticalScrollEnd;

  @override
  State<LeaderQuickActionsPage> createState() => _LeaderQuickActionsPageState();
}

class _LeaderQuickActionsPageState extends State<LeaderQuickActionsPage>
    with SingleTickerProviderStateMixin {
  static const _itemExtent = 72.0;
  static const _initialIndex = 2;

  static const _actions = [
    _QuickAction(label: 'Create Events', route: 'createEvent'),
    _QuickAction(label: 'Manage Events', route: 'clubEvents'),
    _QuickAction(label: 'View Members', route: 'clubMembers'),
    _QuickAction(label: 'View Applications', route: 'leaderApplications'),
    _QuickAction(label: 'Manage Club', route: 'clubDashboard'),
    _QuickAction(label: 'Scan QR Code', route: 'clubEvents'),
  ];

  late final FixedExtentScrollController _wheelController;
  late final AnimationController _arrowController;
  late final Animation<double> _arrowAnim;
  int _selectedIndex = _initialIndex;

  // ── Mid-gesture direction change tracking ─────────────────────────────
  // When the _WheelAngleGuard loses the arena (PageView won for horizontal),
  // the Listener still receives raw pointer events and can scroll the wheel
  // if the user changes direction to vertical mid-gesture.
  bool _guardHandling = false;
  bool _listenerScrolling = false;
  bool _verticalStartDispatched = false; // fire onVerticalScrollStart only once per gesture
  final List<Offset> _recentDeltas = [];
  static const int _windowSize = 5;
  static const double _tan15 = 0.2679; // tan(15°)

  @override
  void initState() {
    super.initState();
    _wheelController = FixedExtentScrollController(initialItem: _initialIndex);
    _arrowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _arrowAnim = Tween<double>(begin: 0, end: 5).animate(
      CurvedAnimation(parent: _arrowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _wheelController.dispose();
    _arrowController.dispose();
    super.dispose();
  }

  /// Checks the sliding window of recent deltas to determine if the current
  /// movement direction is vertical (> 15° from horizontal).
  bool _isCurrentlyVertical() {
    if (_recentDeltas.isEmpty) return false;
    double sumDx = 0, sumDy = 0;
    for (final d in _recentDeltas) {
      sumDx += d.dx.abs();
      sumDy += d.dy.abs();
    }
    return sumDy > sumDx * _tan15;
  }

  void _snapWheel() {
    final int item = (_wheelController.position.pixels / _itemExtent)
        .round()
        .clamp(0, _actions.length - 1);
    _wheelController.animateToItem(
      item,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  void _resetListenerState() {
    _guardHandling = false;
    _listenerScrolling = false;
    _verticalStartDispatched = false;
    _recentDeltas.clear();
  }

  void _navigateTo(int index) {
    final action = _actions[index];
    final clubId = widget.clubId;

    switch (action.route) {
      case 'createEvent':
        context.pushNamed(
          RouteNames.createEvent,
          queryParameters: {'clubId': clubId},
        );
      case 'clubEvents':
        context.pushNamed(
          RouteNames.clubEvents,
          pathParameters: {'id': clubId},
        );
      case 'clubMembers':
        context.pushNamed(
          RouteNames.clubMembers,
          pathParameters: {'id': clubId},
        );
      case 'leaderApplications':
        context.pushNamed(
          RouteNames.leaderApplications,
          pathParameters: {'id': clubId},
        );
      case 'clubDashboard':
        context.pushNamed(
          RouteNames.clubDashboard,
          pathParameters: {'id': clubId},
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Horizontal swipes are now handled by the parent PageView — this page
    // is just the leftmost page in the feed's PageView, so swiping left
    // naturally returns to Main Feed without any GestureDetector needed.
    return Scaffold(
      backgroundColor: const Color(0xFFFEFEFA),
      body: SafeArea(
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) {
            widget.onVerticalScrollEnd?.call(); // unlock on every new gesture
            _resetListenerState();
          },
          onPointerMove: (PointerMoveEvent event) {
            _recentDeltas.add(event.delta);
            if (_recentDeltas.length > _windowSize) {
              _recentDeltas.removeAt(0);
            }

            // Guard owns this gesture — wheel scroll is handled via onUpdate.
            if (_guardHandling) return;

            if (_isCurrentlyVertical()) {
              // Signal the parent ONCE. It sets lock.locked = true right here
              // in phase-1. The drag recognizer (phase-2) then reads the flag
              // and returns 0 from applyPhysicsToUserOffset — same event,
              // zero frame delay.
              if (!_verticalStartDispatched) {
                _verticalStartDispatched = true;
                widget.onVerticalScrollStart?.call();
              }

              _listenerScrolling = true;
              final double pos =
                  (_wheelController.position.pixels - event.delta.dy).clamp(
                _wheelController.position.minScrollExtent,
                _wheelController.position.maxScrollExtent,
              );
              _wheelController.jumpTo(pos);
            }
          },
          onPointerUp: (_) {
            if (_listenerScrolling) _snapWheel();
            widget.onVerticalScrollEnd?.call();
            _resetListenerState();
          },
          onPointerCancel: (_) {
            if (_listenerScrolling) _snapWheel();
            widget.onVerticalScrollEnd?.call();
            _resetListenerState();
          },
          child: RawGestureDetector(
            behavior: HitTestBehavior.translucent,
            gestures: <Type, GestureRecognizerFactory>{
              _WheelAngleGuard:
                  GestureRecognizerFactoryWithHandlers<_WheelAngleGuard>(
                () => _WheelAngleGuard(debugOwner: this),
                (_WheelAngleGuard instance) {
                  instance
                    ..onUpdate = (DragUpdateDetails details) {
                      _guardHandling = true;
                      final double pos =
                          (_wheelController.position.pixels - details.delta.dy)
                              .clamp(
                                _wheelController.position.minScrollExtent,
                                _wheelController.position.maxScrollExtent,
                              );
                      _wheelController.jumpTo(pos);
                    }
                    ..onEnd = (DragEndDetails _) {
                      _snapWheel();
                    };
                },
              ),
            },
            child: ListWheelScrollView.useDelegate(
              controller: _wheelController,
              itemExtent: _itemExtent,
              perspective: 0.001,
              diameterRatio: 10.0,
              physics: const FixedExtentScrollPhysics(),
              onSelectedItemChanged: (i) => setState(() => _selectedIndex = i),
              childDelegate: ListWheelChildBuilderDelegate(
                childCount: _actions.length,
                builder: (context, index) => _buildItem(index),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(int index) {
    final isSelected = index == _selectedIndex;
    final distance = (index - _selectedIndex).abs();

    // Progressive sizing: selected → adjacent → far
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
      1 => AppColors.black.withValues(alpha: 0.7),
      2 => AppColors.greyDark.withValues(alpha: 0.6),
      _ => AppColors.greyDark.withValues(alpha: 0.35),
    };

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (isSelected) {
          _navigateTo(index);
        } else {
          _wheelController.animateToItem(
            index,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                _actions[index].label,
                style: TextStyle(
                  fontFamily: 'Pretendard',
                  fontSize: fontSize,
                  fontWeight: fontWeight,
                  color: color,
                  height: 1.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 10),
              AnimatedBuilder(
                animation: _arrowAnim,
                builder: (_, _) => Transform.translate(
                  offset: Offset(-_arrowAnim.value, 0),
                  child: Icon(
                    Icons.arrow_left_rounded,
                    color: AppColors.greyDark.withValues(alpha: 0.5),
                    size: 28,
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
