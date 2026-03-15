import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PulseLoadingButton extends StatefulWidget {
  const PulseLoadingButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.backgroundColor = AppColors.brand,
    this.foregroundColor = AppColors.black,
  });

  final String text;
  /// If the Future completes with `true`, it is treated as a success 
  /// and the hollow state is kept (animation not reversed).
  final Future<bool> Function() onPressed;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  State<PulseLoadingButton> createState() => _PulseLoadingButtonState();
}

class _PulseLoadingButtonState extends State<PulseLoadingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Offset _tapPosition = Offset.zero;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (_isLoading) return;
    _tapPosition = details.localPosition;
  }

  Future<void> _handleTap() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
    });
    
    // Start pulse animation
    _controller.forward(from: 0.0);
    
    bool isSuccess = false;
    try {
      isSuccess = await widget.onPressed();
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        if (!isSuccess) {
          _controller.reverse();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTap: _handleTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final isDone = _controller.value >= 1.0 && !_isLoading;
          return CustomPaint(
            painter: _PulsePainter(
              progress: _controller.value,
              tapPosition: _tapPosition,
              fillColor: widget.backgroundColor,
              borderColor: widget.backgroundColor,
            ),
            child: Container(
              height: 52, // Standard height for filled buttons in the catalog
              alignment: Alignment.center,
              child: AnimatedOpacity(
                opacity: isDone ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: Text(
                  widget.text,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: widget.foregroundColor,
                  ),
                ),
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
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(26)); // Stadium format

    // 1. Draw border
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawRRect(rrect, borderPaint);

    if (progress >= 1.0) {
      // fully erased, just the border remains
      return;
    }

    // 2. Draw the fill with erasing circle
    canvas.saveLayer(rect, Paint());

    // fill background
    final fillStyle = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    
    // Fill the button shape
    canvas.drawRRect(rrect, fillStyle);

    if (progress > 0) {
      // Calculate max radius needed to cover the entire button from the tap position.
      final dx = math.max(tapPosition.dx, size.width - tapPosition.dx);
      final dy = math.max(tapPosition.dy, size.height - tapPosition.dy);
      // Extra factor to ensure it fully escapes the bounds with feathering
      final maxRadius = math.sqrt(dx * dx + dy * dy);

      // Start with a finger-sized radius initially (minimum ~40.0).
      // At progress = 1.0, ensure currentRadius is large enough that the solid black 
      // portion (the inner 50%) completely covers maxRadius.
      // progress goes from 0.0 -> 1.0. 
      final curvedProgress = Curves.easeOutCubic.transform(progress);
      
      // We want to erase with feathering. 
      // 40.0 is the minimum starting inner radius.
      final currentRadius = 40.0 + (maxRadius * 2.5) * curvedProgress; 

      final erasePaint = Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = RadialGradient(
          colors: const [
            Colors.black,
            Colors.black,
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: tapPosition, radius: currentRadius));

      canvas.drawRect(rect, erasePaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_PulsePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.tapPosition != tapPosition ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor;
  }
}
