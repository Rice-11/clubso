import 'dart:math' show cos, pi;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────
const _kName = 'Ahmad Faiz bin Abdullah';
const _kStudentId = '22WMR08765';
const _kProgram = 'Bachelor of Computer Science';
const _kYear = 'Year 3';
const _kFaculty = 'Faculty of Computing & IT';
const _kUniversity = 'TAR UMT';

// ─────────────────────────────────────────────────────────────────────────────

class PreviewDigitalId extends StatefulWidget {
  const PreviewDigitalId({super.key});

  @override
  State<PreviewDigitalId> createState() => _PreviewDigitalIdState();
}

class _PreviewDigitalIdState extends State<PreviewDigitalId>
    with SingleTickerProviderStateMixin {
  bool _showCheckedInOverlay = false;
  late final AnimationController _overlayAnim;

  @override
  void initState() {
    super.initState();
    _overlayAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _overlayAnim.dispose();
    super.dispose();
  }

  void _triggerOverlay() {
    setState(() => _showCheckedInOverlay = true);
    _overlayAnim.forward(from: 0);
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        _overlayAnim.reverse().then((_) {
          if (mounted) setState(() => _showCheckedInOverlay = false);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.white,
        title: const Text('Digital Student ID'),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.notifications_active_outlined,
              color: Colors.amber,
            ),
            tooltip: 'Demo: Simulate Check-In',
            onPressed: _triggerOverlay,
          ),
        ],
      ),
      body: Stack(
        children: [
          Center(child: const _IdCard()),
          if (_showCheckedInOverlay)
            _CheckedInOverlay(
              animation: _overlayAnim,
              eventTitle: 'Annual Hackathon 2025',
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Coin-flip ID card
// ─────────────────────────────────────────────────────────────────────────────

class _IdCard extends StatefulWidget {
  const _IdCard();

  @override
  State<_IdCard> createState() => _IdCardState();
}

class _IdCardState extends State<_IdCard> with SingleTickerProviderStateMixin {
  double _rotation = 0.0;
  late final AnimationController _snapCtrl;
  Animation<double>? _snapAnim;

  static const double _kSensitivity = pi / 160;
  static const double _kFlickThreshold = 400;

  @override
  void initState() {
    super.initState();
    _snapCtrl = AnimationController(vsync: this)..addListener(_onSnapTick);
  }

  @override
  void dispose() {
    _snapCtrl.dispose();
    super.dispose();
  }

  void _onSnapTick() {
    final anim = _snapAnim;
    if (anim != null) setState(() => _rotation = anim.value);
  }

  void _onDragUpdate(DragUpdateDetails d) {
    _snapCtrl.stop();
    setState(() => _rotation -= d.delta.dx * _kSensitivity);
  }

  void _onDragEnd(DragEndDetails d) {
    final pxVel = -d.velocity.pixelsPerSecond.dx;
    final halfTurns = _rotation / pi;

    final double target;
    if (pxVel.abs() > _kFlickThreshold) {
      target = pxVel > 0
          ? (halfTurns.floor() + 1) * pi
          : (halfTurns.ceil() - 1) * pi;
    } else {
      target = halfTurns.round() * pi;
    }

    final dist = (target - _rotation).abs();
    _snapCtrl.duration = Duration(
      milliseconds: (dist / pi * 300 + 150).clamp(150, 650).toInt(),
    );
    _snapAnim = Tween<double>(begin: _rotation, end: target).animate(
      CurvedAnimation(parent: _snapCtrl, curve: Curves.decelerate),
    );
    _snapCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final showBack = cos(_rotation) < 0;

    Widget face = showBack
        ? Transform(
            transform: Matrix4.identity()..rotateY(pi),
            alignment: Alignment.center,
            child: const _CardBack(),
          )
        : const _CardFront();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      child: GestureDetector(
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: _onDragEnd,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(_rotation),
          child: AspectRatio(
            aspectRatio: 0.72,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.85),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 40,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: face,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Front face ──────────────────────────────────────────────────────────────

class _CardFront extends StatelessWidget {
  const _CardFront();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Colors.white),

        // Centre content
        Positioned(
          top: 0,
          left: 16,
          right: 16,
          bottom: 76,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // University name
              Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.school_rounded,
                    color: AppColors.brand,
                    size: 13,
                  ),
                  SizedBox(width: 5),
                  Text(
                    _kUniversity,
                    style: TextStyle(
                      color: AppColors.greyDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.2,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Avatar
              CircleAvatar(
                radius: 54,
                backgroundColor: AppColors.brandLight,
                child: Text(
                  _kName[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Student name
              const Text(
                _kName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.black,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 5),

              // Programme
              const Text(
                _kProgram,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.greyDark,
                  fontSize: 12,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              const Text(
                _kYear,
                style: TextStyle(
                  color: AppColors.grey,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),

        // Bottom info bar
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _FrontGlassBar(),
        ),
      ],
    );
  }
}

class _FrontGlassBar extends StatelessWidget {
  const _FrontGlassBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0x14000000), width: 1),
        ),
      ),
      child: Row(
        children: [
          // Small avatar
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.brandLight,
            child: Text(
              _kName[0].toUpperCase(),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Student ID + faculty
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _kStudentId,
                  style: TextStyle(
                    color: AppColors.black,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
                Text(
                  _kFaculty,
                  style: TextStyle(
                    color: AppColors.greyDark,
                    fontSize: 11,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Swipe pill
          const _SwipePill(),
        ],
      ),
    );
  }
}

// ─── Swipe pill ───────────────────────────────────────────────────────────────

class _SwipePill extends StatefulWidget {
  const _SwipePill();

  @override
  State<_SwipePill> createState() => _SwipePillState();
}

class _SwipePillState extends State<_SwipePill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _slide;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
    _slide = Tween<double>(begin: -4, end: 4).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    _opacity = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) => Opacity(
        opacity: _opacity.value,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.black.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.black.withValues(alpha: 0.12),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.translate(
                offset: Offset(_slide.value, 0),
                child: const Icon(
                  Icons.swipe_rounded,
                  size: 14,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(width: 5),
              const Text(
                'Flip for QR',
                style: TextStyle(
                  color: AppColors.black,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Back face ───────────────────────────────────────────────────────────────

class _CardBack extends StatelessWidget {
  const _CardBack();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Dark gradient background
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF2A4D3E),
                Color(0xFF1A3330),
                Color(0xFF0D1C18),
              ],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
        ),

        // Radial brand glow
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.8, -0.8),
                radius: 1.1,
                colors: [
                  AppColors.brand.withValues(alpha: 0.28),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Top label
        const Positioned(
          top: 24,
          left: 20,
          right: 20,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.qr_code_2_rounded, color: Colors.white60, size: 14),
              SizedBox(width: 6),
              Text(
                'Scan to Check In',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

        // QR placeholder on a white card
        Center(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Container(
              width: 158,
              height: 158,
              color: Colors.white,
              child: const Icon(
                Icons.qr_code_2_rounded,
                size: 120,
                color: AppColors.black,
              ),
            ),
          ),
        ),

        // Bottom frosted glass bar
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _BackGlassBar(),
        ),
      ],
    );
  }
}

class _BackGlassBar extends StatelessWidget {
  const _BackGlassBar();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.white],
        stops: [0.0, 0.42],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
            color: Colors.white.withValues(alpha: 0.08),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _kName,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _kStudentId,
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Flip-back pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                      width: 1,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.swipe_rounded,
                        size: 13,
                        color: Colors.white60,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Flip back',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Checked-in overlay ───────────────────────────────────────────────────────

class _CheckedInOverlay extends StatelessWidget {
  const _CheckedInOverlay({
    required this.animation,
    this.eventTitle,
  });

  final Animation<double> animation;
  final String? eventTitle;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: Container(
        color: Colors.black87,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: CurvedAnimation(
                  parent: animation,
                  curve: Curves.elasticOut,
                ),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    color: AppColors.brand,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: AppColors.black,
                    size: 56,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Checked In!',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (eventTitle != null) ...[
                const SizedBox(height: 8),
                Text(
                  eventTitle!,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
