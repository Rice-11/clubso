import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Standard filled button for the CLUBSO design system.
///
/// Applies the Figma inner shadow (X=0.5 Y=0.8 Blur=4 F8F9FA@50%) via
/// [ClipRRect] + [Material] + [InkWell] + [CustomPaint].
///
/// Full-width (height 52, width ∞) by default — the standard bottom-CTA layout.
/// Set [inline: true] for compact card/list-row buttons.
///
/// For irreversible single-submission actions (apply, join, leave, submit),
/// use [PulseLoadingButton] to get the loading → success → failure animation.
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

  /// If true, the button sizes to its content (no forced height/width).
  /// Use for compact buttons inside cards or list rows.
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

    // Full-width CTA — 52 px tall, inner shadow via Stack so the painter
    // fills the whole button rather than being constrained by the child.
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

/// Paints the Figma inner shadow: X=0.5, Y=0.8, Blur=4, F8F9FA@50%.
///
/// The source rect is drawn above the canvas top (Y=−12 to Y=0.8).
/// MaskFilter.blur (sigma=4) bleeds ~12 px downward as a subtle highlight.
/// The enclosing [ClipRRect] clips it to the pill shape.
class _InnerShadowPainter extends CustomPainter {
  const _InnerShadowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0.5, -12, size.width - 0.5, 12.8),
      Paint()
        ..color = const Color(0x80F8F9FA) // F8F9FA @ 50 %
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );
  }

  @override
  bool shouldRepaint(_InnerShadowPainter _) => false;
}
