/// Leader Quick Actions page — scroll-wheel menu revealed by swiping right
/// from the Feed screen. Only visible to club leaders (canManageClub).
///
/// Uses a ListWheelScrollView for a focus-wheel effect: the center item is
/// large and bold, items above/below shrink and fade progressively.
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  static const _initialIndex = 3;

  static const _actions = [
    _QuickAction(label: 'Create Events', route: 'createEvent'),
    _QuickAction(label: 'Create Post', route: 'createPost'),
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

  // Velocity tracker — reset on every new gesture so fling momentum is
  // always measured against the current gesture only.
  late VelocityTracker _velocityTracker;

  // Minimum leftward velocity (px/s) to trigger swipe-left navigation.
  static const double _kSwipeNavigateVelocity = 400.0;

  @override
  void initState() {
    super.initState();
    _velocityTracker = VelocityTracker.withKind(PointerDeviceKind.touch);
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

  // Computes the snap target accounting for fling momentum.
  // velocityDy: positive = finger moved down = scroll toward lower indices.
  // We invert the sign because pixels and index increase together (higher
  // item = higher scroll position), but down-finger decreases pixels.
  int _snapTarget(double velocityDy) {
    final int nearest = (_wheelController.position.pixels / _itemExtent)
        .round()
        .clamp(0, _actions.length - 1);
    // Only apply fling offset for deliberate throws (≥ 600 px/s).
    // Below that threshold the user is hovering or dragging slowly — snap
    // to nearest rather than overshooting into an unexpected slot.
    if (velocityDy.abs() < 600) return nearest;
    final int fling = (-velocityDy / _itemExtent * 0.20).round().clamp(-3, 3);
    return (nearest + fling).clamp(0, _actions.length - 1);
  }

  void _snapWheel({double velocityDy = 0}) {
    final int target = _snapTarget(velocityDy);
    final int distance = (target - _selectedIndex).abs().clamp(1, 4);
    _wheelController.animateToItem(
      target,
      // Duration scales with distance so a 1-step click is crisp (220 ms)
      // and a 4-step fling still decelerates naturally (340 ms).
      duration: Duration(milliseconds: 180 + distance * 40),
      // easeOutQuart decelerates more sharply than easeOutCubic — the drum
      // stops with a decisive "clunk" instead of a smooth coast.
      curve: Curves.easeOutQuart,
    );
  }

  void _resetListenerState() {
    _guardHandling = false;
    _listenerScrolling = false;
    _verticalStartDispatched = false;
    _recentDeltas.clear();
    _velocityTracker = VelocityTracker.withKind(PointerDeviceKind.touch);
  }

  void _navigateTo(int index) {
    final action = _actions[index];
    final clubId = widget.clubId;
    const extra = kSwipeFromLeft;

    switch (action.route) {
      case 'createEvent':
        context.pushNamed(
          RouteNames.createEvent,
          queryParameters: {'clubId': clubId},
          extra: extra,
        );
      case 'createPost':
        context.pushNamed(
          RouteNames.createPost,
          queryParameters: {'clubId': clubId},
          extra: extra,
        );
      case 'clubEvents':
        context.pushNamed(
          RouteNames.clubEvents,
          pathParameters: {'id': clubId},
          extra: extra,
        );
      case 'clubMembers':
        context.pushNamed(
          RouteNames.clubMembers,
          pathParameters: {'id': clubId},
          extra: extra,
        );
      case 'leaderApplications':
        context.pushNamed(
          RouteNames.leaderApplications,
          pathParameters: {'id': clubId},
          extra: extra,
        );
      case 'clubDashboard':
        context.pushNamed(
          RouteNames.clubDashboard,
          pathParameters: {'id': clubId},
          extra: extra,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Horizontal swipes are now handled by the parent PageView — this page
    // is just the leftmost page in the feed's PageView, so swiping left
    // naturally returns to Main Feed without any GestureDetector needed.
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) {
            widget.onVerticalScrollEnd?.call(); // unlock on every new gesture
            _resetListenerState();
          },
          onPointerMove: (PointerMoveEvent event) {
            _velocityTracker.addPosition(event.timeStamp, event.position);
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
            if (_listenerScrolling || _guardHandling) {
              if (_listenerScrolling) {
                _snapWheel(
                  velocityDy:
                      _velocityTracker.getVelocity().pixelsPerSecond.dy,
                );
              }
            } else {
              // Swipe-left shortcut: navigate to the selected item without
              // tapping — mirrors the bouncing arrow hint on the focused item.
              final dx = _velocityTracker.getVelocity().pixelsPerSecond.dx;
              if (dx > _kSwipeNavigateVelocity) {
                _navigateTo(_selectedIndex);
              }
            }
            widget.onVerticalScrollEnd?.call();
            _resetListenerState();
          },
          onPointerCancel: (_) {
            if (_listenerScrolling) _snapWheel(); // no fling on cancel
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
                      if (details.sourceTimeStamp != null) {
                        _velocityTracker.addPosition(
                          details.sourceTimeStamp!,
                          details.globalPosition,
                        );
                      }
                      final double pos =
                          (_wheelController.position.pixels - details.delta.dy)
                              .clamp(
                                _wheelController.position.minScrollExtent,
                                _wheelController.position.maxScrollExtent,
                              );
                      _wheelController.jumpTo(pos);
                    }
                    ..onEnd = (DragEndDetails _) {
                      _snapWheel(
                        velocityDy: _velocityTracker
                            .getVelocity()
                            .pixelsPerSecond
                            .dy,
                      );
                    };
                },
              ),
            },
            child: ListWheelScrollView.useDelegate(
              controller: _wheelController,
              itemExtent: _itemExtent,
              // Tight cylinder: same as CupertinoPicker (1.07) but slightly
              // thicker for the label lengths here. Items at ±1 step are
              // visibly angled away — analogue drum, not a flat list.
              perspective: 0.001,
              diameterRatio: 10.0,
              // NeverScrollableScrollPhysics prevents the wheel's own
              // FixedExtentScrollPhysics from firing createBallisticSimulation
              // on every jumpTo call (jumpTo always ends with goBallistic(0)),
              // which was the root cause of the "forces you up or down" feel.
              // animateToItem works independently of physics and is unaffected.
              physics: const NeverScrollableScrollPhysics(),
              onSelectedItemChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _selectedIndex = i);
              },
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

  // ── Continuous style interpolation ───────────────────────────────────────
  //
  // Each helper takes `d` — the absolute fractional distance of an item from
  // the wheel's current centre (e.g. d=0.5 = halfway between two items).
  // All properties interpolate linearly across three distance bands:
  //   [0 → 1]  selected  → adjacent
  //   [1 → 2]  adjacent  → far
  //   [2 → 3]  far       → very far
  // This makes the size / weight / colour transition continuous and follows
  // the finger in real time rather than snapping on each integer index step.

  static double _lerp(double a, double b, double t) =>
      a + (b - a) * t.clamp(0.0, 1.0);

  static double _fontSize(double d) {
    if (d <= 1.0) return _lerp(32.0, 24.0, d);
    if (d <= 2.0) return _lerp(24.0, 18.0, d - 1.0);
    if (d <= 3.0) return _lerp(18.0, 14.0, d - 2.0);
    return 14.0;
  }

  // Weight is tied to the integer selected index (not continuous absDist) so
  // it never jumps mid-drag. The AnimatedDefaultTextStyle in _buildItem
  // animates the change over ~160 ms whenever _selectedIndex updates.
  static FontWeight _fontWeightForDist(int dist) => switch (dist) {
    0 => FontWeight.w600,
    1 => FontWeight.w500,
    2 => FontWeight.w400,
    _ => FontWeight.w300,
  };

  static double _itemOpacity(double d) {
    // Steeper falloff emphasises the single active slot — adjacent items
    // already read as "out of focus" at d=1, distant ones nearly invisible.
    if (d <= 1.0) return _lerp(1.0, 0.45, d);
    if (d <= 2.0) return _lerp(0.45, 0.25, d - 1.0);
    if (d <= 3.0) return _lerp(0.25, 0.12, d - 2.0);
    return 0.12;
  }

  static Color _itemColor(double d) {
    final double op = _itemOpacity(d);
    if (d <= 1.0) return AppColors.greyDark.withValues(alpha: op);
    // Blend base colour from greyDark → grey beyond distance 1
    final Color base = Color.lerp(
      AppColors.greyDark,
      AppColors.grey,
      (d - 1.0).clamp(0.0, 1.0),
    )!;
    return base.withValues(alpha: op);
  }

  Widget _buildItem(int index) {
    // AnimatedBuilder listens to the scroll controller so this item rebuilds
    // on every scroll frame, giving a perfectly continuous style transition
    // instead of a discrete snap when _selectedIndex changes.
    return AnimatedBuilder(
      animation: _wheelController,
      builder: (context, _) {
        // Fractional distance of this item from the current wheel centre.
        // e.g. halfway between items 2 and 3 (pixels=180, itemExtent=72):
        // item 2 → absDist = 0.5, item 0 → absDist = 2.5.
        final double absDist = (_wheelController.hasClients &&
                _wheelController.position.hasPixels)
            ? (_wheelController.position.pixels / _itemExtent - index).abs()
            : (index - _initialIndex).abs().toDouble();

        // Scale factor from a fixed 32px base — avoids changing fontSize per
        // frame. Transform.scale is compositor-only (no TextPainter.layout()).
        final double scale = _fontSize(absDist) / 32.0;

        // Integer distance — weight only changes at item-boundary crossings,
        // never mid-drag. AnimatedDefaultTextStyle below animates the step.
        final FontWeight weight =
            _fontWeightForDist((index - _selectedIndex).abs());

        // Arrow belongs to exactly one item at all times — the one nearest
        // the current scroll centre. round() always resolves ties (e.g. absDist
        // == 0.5 for two items simultaneously) to a single index, so the
        // arrow never appears on two items at once while hovering between them.
        final int nearestIndex = (_wheelController.hasClients &&
                _wheelController.position.hasPixels)
            ? (_wheelController.position.pixels / _itemExtent)
                .round()
                .clamp(0, _actions.length - 1)
            : _initialIndex;
        final double arrowOpacity = index == nearestIndex
            ? (1.0 - absDist).clamp(0.0, 1.0)
            : 0.0;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (_selectedIndex == index) {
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
                  child: Transform.scale(
                    scale: scale,
                    alignment: Alignment.centerLeft,
                    // AnimatedDefaultTextStyle animates fontWeight when
                    // _selectedIndex changes (on snap), giving a smooth
                    // weight transition without mid-drag jumps.
                    // Color lives on Text.style so it stays continuous
                    // (driven by absDist every frame, not lerped).
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOut,
                      style: TextStyle(
                        fontFamily: 'Pretendard',
                        fontSize: 32.0,
                        fontWeight: weight,
                        height: 1.2,
                      ),
                      child: Text(
                        _actions[index].label,
                        style: TextStyle(color: _itemColor(absDist)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                if (arrowOpacity > 0.01)
                  AnimatedBuilder(
                    animation: _arrowAnim,
                    builder: (_, _) => Transform.translate(
                      // Bounce amplitude scales with proximity to centre so
                      // the pulse materialises as the item slides into focus.
                      offset: Offset(-_arrowAnim.value * arrowOpacity, 0),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Icon(
                          Icons.arrow_left_rounded,
                          // Colour alpha instead of Opacity widget — no saveLayer
                          color: AppColors.greyDark
                              .withValues(alpha: 0.5 * arrowOpacity),
                          size: 28,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
