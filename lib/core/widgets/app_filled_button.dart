import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Standard filled pill button with a subtle top highlight.
///
/// Full-width by default; set [inline] to true inside cards or rows.
/// Use [PulseLoadingButton] for actions that need loading and success feedback.
class AppFilledButton extends StatelessWidget {
  const AppFilledButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.backgroundColor = AppColors.brand,
    this.foregroundColor = AppColors.white,
    this.inline = false,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final Color backgroundColor;
  final Color foregroundColor;

  /// Sizes the button to its content instead of stretching full width.
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;
    final bgColor =
        isEnabled ? backgroundColor : backgroundColor.withValues(alpha: 0.45);
    final fgColor =
        isEnabled ? foregroundColor : foregroundColor.withValues(alpha: 0.6);

    final styledChild = DefaultTextStyle.merge(
      style: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: inline ? 14.0 : 16.0,
        fontWeight: FontWeight.w600,
        color: fgColor,
      ),
      child: IconTheme.merge(
        data: IconThemeData(color: fgColor, size: inline ? 18.0 : 20.0),
        child: child,
      ),
    );

    if (inline) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Material(
          color: bgColor,
          child: InkWell(
            onTap: onPressed,
            splashColor: Colors.black12,
            highlightColor: Colors.black.withValues(alpha: 0.05),
            child: CustomPaint(
              painter: isEnabled ? const _InnerShadowPainter() : null,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Center(child: styledChild),
              ),
            ),
          ),
        ),
      );
    }

    // Wrap in a Stack so the highlight covers the whole button.
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Material(
          color: bgColor,
          child: InkWell(
            onTap: onPressed,
            splashColor: Colors.black12,
            highlightColor: Colors.black.withValues(alpha: 0.05),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (isEnabled)
                  CustomPaint(painter: const _InnerShadowPainter()),
                Center(child: styledChild),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws a subtle white glow along the top edge of the button.
class _InnerShadowPainter extends CustomPainter {
  const _InnerShadowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0.5, -12, size.width - 0.5, 12.8),
      Paint()
        ..color = const Color(0x80F8F9FA)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );
  }

  @override
  bool shouldRepaint(_InnerShadowPainter _) => false;
}
