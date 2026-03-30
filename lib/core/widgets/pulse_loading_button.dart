import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/theme.dart';

enum _ButtonState { idle, loading, success, failure }

class PulseLoadingButton extends StatefulWidget {
  const PulseLoadingButton({
    super.key,
    required this.text,
    required this.successText,
    required this.failureText,
    required this.onPressed,
    this.backgroundColor = AppColors.brand,
    this.foregroundColor = AppColors.white,
  });

  final String text;

  /// Revealed below the erased fill on success.
  final String successText;

  /// Shown over the intact fill on failure; auto-resets after 2.5 s.
  final String failureText;

  /// Return `true` → success (erase + reveal).
  /// Return `false` → failure (shake + error, auto-reset).
  final Future<bool> Function() onPressed;

  final Color backgroundColor;
  final Color foregroundColor;

  @override
  State<PulseLoadingButton> createState() => _PulseLoadingButtonState();
}

class _PulseLoadingButtonState extends State<PulseLoadingButton>
    with TickerProviderStateMixin {
  late final AnimationController _eraseController;
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;

  _ButtonState _state = _ButtonState.idle;
  Offset _tapPosition = Offset.zero;

  @override
  void initState() {
    super.initState();

    _eraseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );

    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -4.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -4.0, end: 4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 4.0, end: -4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -4.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _shakeController, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _eraseController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    _tapPosition = details.localPosition;
  }

  Future<void> _handleTap() async {
    if (_state != _ButtonState.idle) return;
    setState(() => _state = _ButtonState.loading);

    bool isSuccess = false;
    try {
      isSuccess = await widget.onPressed();
    } catch (_) {
      isSuccess = false;
    }

    if (!mounted) return;

    if (isSuccess) {
      setState(() => _state = _ButtonState.success);
      _eraseController.forward(from: 0.0);
    } else {
      setState(() => _state = _ButtonState.failure);
      _shakeController.forward(from: 0.0);
      await Future.delayed(const Duration(milliseconds: 2500));
      if (mounted && _state == _ButtonState.failure) {
        setState(() => _state = _ButtonState.idle);
        _shakeController.reset();
      }
    }
  }

  /// The foreground widget keyed by state — drives the AnimatedSwitcher.
  /// Each key change triggers a crossfade to the new content.
  Widget _foreground() {
    final style = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: widget.foregroundColor,
    );

    switch (_state) {
      case _ButtonState.idle:
        return Text(widget.text, key: const ValueKey('idle'), style: style);

      case _ButtonState.loading:
        // Spinner only — no competing text, keeps the transition minimal.
        return SizedBox(
          key: const ValueKey('loading'),
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: widget.foregroundColor,
          ),
        );

      case _ButtonState.success:
        // Layer 1 handles the reveal — nothing in the foreground layer.
        return const SizedBox.shrink(key: ValueKey('success'));

      case _ButtonState.failure:
        return Text(widget.failureText, key: const ValueKey('failure'), style: style);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTap: _handleTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_eraseController, _shakeController]),
        builder: (context, _) {
          final p = _eraseController.value;
          // Success text fades in during the second half of the erase.
          final successOpacity = ((p - 0.5) * 2.0).clamp(0.0, 1.0);

          return Transform.translate(
            offset: Offset(_shakeAnimation.value, 0),
            child: SizedBox(
              height: 52,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // ── Layer 1: success text ────────────────────────────────
                  // Below the fill — revealed as the erase expands.
                  Opacity(
                    opacity: successOpacity,
                    child: Text(
                      widget.successText,
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: widget.backgroundColor,
                      ),
                    ),
                  ),

                  // ── Layer 2: fill + border + inner shadow ────────────────
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _PulsePainter(
                        progress: p,
                        tapPosition: _tapPosition,
                        fillColor: widget.backgroundColor,
                        borderColor: widget.backgroundColor,
                      ),
                    ),
                  ),

                  // ── Layer 3: foreground content ──────────────────────────
                  // AnimatedSwitcher crossfades between idle text, spinner,
                  // and failure text — no overlap, no sudden jumps.
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    // Fade-through: outgoing finishes before incoming starts —
                    // no moment where both widgets are visible simultaneously.
                    switchOutCurve: const Interval(0.5, 1.0, curve: Curves.easeOut),
                    switchInCurve: const Interval(0.5, 1.0, curve: Curves.easeIn),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: child,
                    ),
                    child: _foreground(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  final double progress;
  final Offset tapPosition;
  final Color fillColor;
  final Color borderColor;

  _PulsePainter({
    required this.progress,
    required this.tapPosition,
    required this.fillColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(26));

    // 1. Border — persists through all states.
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    if (progress >= 1.0) return;

    // 2. Fill layer.
    canvas.saveLayer(rect, Paint());

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );

    // 3. Inner shadow — erases with the fill.
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      Rect.fromLTWH(0.5, -12, size.width - 0.5, 12.8),
      Paint()
        ..color = const Color(0x80F8F9FA)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );
    canvas.restore();

    // 4. Radial erase from tap point (success path only).
    if (progress > 0) {
      final dx = math.max(tapPosition.dx, size.width - tapPosition.dx);
      final dy = math.max(tapPosition.dy, size.height - tapPosition.dy);
      final maxRadius = math.sqrt(dx * dx + dy * dy);
      final currentRadius =
          40.0 + (maxRadius * 2.5) * Curves.easeOutCubic.transform(progress);

      canvas.drawRect(
        rect,
        Paint()
          ..blendMode = BlendMode.dstOut
          ..shader = RadialGradient(
            colors: const [Colors.black, Colors.black, Colors.transparent],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(
            Rect.fromCircle(center: tapPosition, radius: currentRadius),
          ),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_PulsePainter old) =>
      old.progress != progress ||
      old.tapPosition != tapPosition ||
      old.fillColor != fillColor ||
      old.borderColor != borderColor;
}
