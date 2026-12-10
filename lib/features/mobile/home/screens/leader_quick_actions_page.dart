/// Scroll-wheel quick actions menu shown by swiping right from the Feed (club leaders only).
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';

// Decides after 8px of movement whether the swipe is vertical (scroll the wheel)
// or horizontal (let the parent PageView swipe back). Because 8px is shorter
// than PageView's 18px threshold, vertical swipes win cleanly.
class _WheelAngleGuard extends OneSequenceGestureRecognizer {
  _WheelAngleGuard({super.debugOwner});

  GestureDragUpdateCallback? onUpdate;
  GestureDragEndCallback? onEnd;

  static const double _tan15 = 0.2679; // tan(15 deg)
  static const double _decisionPx = 8.0;

  Offset _origin = Offset.zero;
  bool? _resolved; // null = undecided, true = vertical wheel, false = horizontal page swipe

  @override
  void addAllowedPointer(PointerDownEvent event) {
    startTrackingPointer(event.pointer, event.transform);
    // Use screen-space position so PageView slide animations don't skew the swipe angle.
    _origin = event.position;
    _resolved = null;
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      if (_resolved == null) {
        final Offset d = event.position - _origin;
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

class _QuickAction {
  const _QuickAction({required this.label, required this.route});

  final String label;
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

  /// Called right away when a vertical swipe starts so the parent can lock horizontal paging.
  final VoidCallback? onVerticalScrollStart;

  /// Called when the touch ends so the parent can unlock paging.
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

  // Tracks if the user changes from a horizontal swipe to a vertical one mid-gesture.
  bool _guardHandling = false;
  bool _listenerScrolling = false;
  bool _verticalStartDispatched = false;
  final List<Offset> _recentDeltas = [];
  static const int _windowSize = 5;
  static const double _tan15 = 0.2679;

  // Reset per gesture so fling speed only uses the current swipe.
  late VelocityTracker _velocityTracker;

  // Minimum leftward swipe speed (px/s) to open the selected action.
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

  bool _isCurrentlyVertical() {
    if (_recentDeltas.isEmpty) return false;
    double sumDx = 0, sumDy = 0;
    for (final d in _recentDeltas) {
      sumDx += d.dx.abs();
      sumDy += d.dy.abs();
    }
    return sumDy > sumDx * _tan15;
  }

  // Pick which item to snap to, factoring in fling speed (swiping down moves to lower items).
  int _snapTarget(double velocityDy) {
    final int nearest = (_wheelController.position.pixels / _itemExtent)
        .round()
        .clamp(0, _actions.length - 1);
    // Only fling extra items on fast swipes (>= 600 px/s); slow drags snap to the closest item.
    if (velocityDy.abs() < 600) return nearest;
    final int fling = (-velocityDy / _itemExtent * 0.20).round().clamp(-3, 3);
    return (nearest + fling).clamp(0, _actions.length - 1);
  }

  void _snapWheel({double velocityDy = 0}) {
    final int target = _snapTarget(velocityDy);
    final int distance = (target - _selectedIndex).abs().clamp(1, 4);
    _wheelController.animateToItem(
      target,
      // Scale snap duration by distance (220ms-340ms) and use easeOutQuart for a crisp stop.
      duration: Duration(milliseconds: 180 + distance * 40),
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
    // The parent PageView handles swiping back to the feed, so no extra swipe handler is needed here.
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) {
            widget.onVerticalScrollEnd?.call(); // Unlock paging at the start of every new touch.
            _resetListenerState();
          },
          onPointerMove: (PointerMoveEvent event) {
            _velocityTracker.addPosition(event.timeStamp, event.position);
            _recentDeltas.add(event.delta);
            if (_recentDeltas.length > _windowSize) {
              _recentDeltas.removeAt(0);
            }

            // The angle guard already claimed this gesture.
            if (_guardHandling) return;

            if (_isCurrentlyVertical()) {
              // Lock parent horizontal paging on the first vertical move so both don't scroll at once.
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
              // Fast swipe right opens the selected item without needing a tap.
              final dx = _velocityTracker.getVelocity().pixelsPerSecond.dx;
              if (dx > _kSwipeNavigateVelocity) {
                _navigateTo(_selectedIndex);
              }
            }
            widget.onVerticalScrollEnd?.call();
            _resetListenerState();
          },
          onPointerCancel: (_) {
            if (_listenerScrolling) _snapWheel(); // Snap without fling if the touch is cancelled.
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
              // Slight 3D curve so adjacent items tilt away like a physical wheel.
              perspective: 0.001,
              diameterRatio: 10.0,
              // Disable built-in wheel physics so jumpTo doesn't fight manual dragging; animateToItem still works.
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

  // Smoothly shrink and fade items based on how far they are from the center of the wheel.
  static double _lerp(double a, double b, double t) =>
      a + (b - a) * t.clamp(0.0, 1.0);

  static double _fontSize(double d) {
    if (d <= 1.0) return _lerp(32.0, 24.0, d);
    if (d <= 2.0) return _lerp(24.0, 18.0, d - 1.0);
    if (d <= 3.0) return _lerp(18.0, 14.0, d - 2.0);
    return 14.0;
  }

  // Font weight steps at integer items and animates smoothly so it doesn't flicker mid-drag.
  static FontWeight _fontWeightForDist(int dist) => switch (dist) {
    0 => FontWeight.w600,
    1 => FontWeight.w500,
    2 => FontWeight.w400,
    _ => FontWeight.w300,
  };

  static double _itemOpacity(double d) {
    // Fade side items quickly so the center choice stands out.
    if (d <= 1.0) return _lerp(1.0, 0.45, d);
    if (d <= 2.0) return _lerp(0.45, 0.25, d - 1.0);
    if (d <= 3.0) return _lerp(0.25, 0.12, d - 2.0);
    return 0.12;
  }

  static Color _itemColor(double d) {
    final double op = _itemOpacity(d);
    if (d <= 1.0) return AppColors.greyDark.withValues(alpha: op);
    final Color base = Color.lerp(
      AppColors.greyDark,
      AppColors.grey,
      (d - 1.0).clamp(0.0, 1.0),
    )!;
    return base.withValues(alpha: op);
  }

  Widget _buildItem(int index) {
    return AnimatedBuilder(
      animation: _wheelController,
      builder: (context, _) {
        // Distance in items from the center of the wheel (0.5 = halfway between two items).
        final double absDist = (_wheelController.hasClients &&
                _wheelController.position.hasPixels)
            ? (_wheelController.position.pixels / _itemExtent - index).abs()
            : (index - _initialIndex).abs().toDouble();

        // Scale from a fixed 32px font so we don't re-layout text every frame.
        final double scale = _fontSize(absDist) / 32.0;

        final FontWeight weight =
            _fontWeightForDist((index - _selectedIndex).abs());

        // Round to one index so the arrow never shows on two items at once while between slots.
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
                    // Keep color outside AnimatedDefaultTextStyle so it updates smoothly every frame.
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
                      // Fade the arrow bounce in as the item nears the center.
                      offset: Offset(-_arrowAnim.value * arrowOpacity, 0),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Icon(
                          Icons.arrow_left_rounded,
                          // Use color alpha instead of Opacity to avoid extra offscreen rendering.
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
