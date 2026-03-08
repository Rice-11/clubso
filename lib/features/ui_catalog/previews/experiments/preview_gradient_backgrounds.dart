/// Preview: Gradient background options for the login screen redesign.
///
/// Compare different animated gradient approaches side-by-side using
/// the app's brand colour palette. Tap any card to see it full-screen.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

import '../../../../core/theme/theme.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Main preview screen — grid of gradient options
// ═══════════════════════════════════════════════════════════════════════════

class PreviewGradientBackgrounds extends StatelessWidget {
  const PreviewGradientBackgrounds({super.key});

  static const _options = <_GradientOption>[
    _GradientOption(
      title: 'Animated Mesh',
      subtitle: 'mesh_gradient package — fluid organic motion',
      tag: 'RECOMMENDED',
      builder: _AnimatedMeshDemo.new,
    ),
    _GradientOption(
      title: 'Layered Blob Gradient',
      subtitle: 'Overlapping radial blobs with drift animation',
      tag: 'NO DEPS',
      builder: _LayeredBlobDemo.new,
    ),
    _GradientOption(
      title: 'Animated Linear Gradient',
      subtitle: 'Smoothly rotating linear gradient',
      tag: 'NO DEPS',
      builder: _AnimatedLinearDemo.new,
    ),
    _GradientOption(
      title: 'Animated Radial Gradient',
      subtitle: 'Pulsing radial gradient with color cycling',
      tag: 'NO DEPS',
      builder: _AnimatedRadialDemo.new,
    ),
    _GradientOption(
      title: 'Animated Sweep Gradient',
      subtitle: 'Rotating sweep/conic gradient',
      tag: 'NO DEPS',
      builder: _AnimatedSweepDemo.new,
    ),
    _GradientOption(
      title: 'Aurora / Northern Lights',
      subtitle: 'Multi-layer wavy bands with soft blur',
      tag: 'NO DEPS',
      builder: _AuroraDemo.new,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gradient Backgrounds'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Info banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.deepPurple.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.deepPurple.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: Colors.deepPurple),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tap any option to see it full-screen. '
                    'All use the brand colour palette.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Option cards
          for (final opt in _options) ...[
            _GradientCard(option: opt),
            const SizedBox(height: 12),
          ],

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Data class for each gradient option
// ═══════════════════════════════════════════════════════════════════════════

class _GradientOption {
  const _GradientOption({
    required this.title,
    required this.subtitle,
    this.tag,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final String? tag;
  final Widget Function({Key? key}) builder;
}

// ═══════════════════════════════════════════════════════════════════════════
// Tappable card that shows a small preview + opens full-screen
// ═══════════════════════════════════════════════════════════════════════════

class _GradientCard extends StatelessWidget {
  const _GradientCard({required this.option});

  final _GradientOption option;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => _FullScreenPreview(option: option)),
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.grey),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Mini preview area
            SizedBox(
              height: 180,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(15),
                ),
                child: option.builder(),
              ),
            ),
            // Label area
            Container(
              color: AppColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                option.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (option.tag != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: option.tag == 'RECOMMENDED'
                                      ? AppColors.brand
                                      : AppColors.info.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  option.tag!,
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: option.tag == 'RECOMMENDED'
                                        ? AppColors.black
                                        : AppColors.info,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          option.subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.fullscreen, color: AppColors.greyDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Full-screen preview wrapper
// ═══════════════════════════════════════════════════════════════════════════

class _FullScreenPreview extends StatelessWidget {
  const _FullScreenPreview({required this.option});

  final _GradientOption option;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(option.title),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          option.builder(),
          // Overlay: simulated login form silhouette so you can see
          // how the gradient looks *behind* a card.
          Center(child: _MockLoginCard()),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Mock login card overlay (glassmorphic)
// ═══════════════════════════════════════════════════════════════════════════

class _MockLoginCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: 320,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_balance_rounded,
                size: 48,
                color: Colors.white.withValues(alpha: 0.9),
              ),
              const SizedBox(height: 12),
              Text(
                'Welcome back',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.95),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Sign in to your CLUBSO account',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 24),
              // Email field mock
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  'student@university.edu.my',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Password field mock
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  '••••••••',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Button mock
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Sign In',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.95),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 1. Animated Mesh Gradient (mesh_gradient package)
// ═══════════════════════════════════════════════════════════════════════════

class _AnimatedMeshDemo extends StatelessWidget {
  const _AnimatedMeshDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedMeshGradient(
      colors: const [
        AppColors.brand, // sage green
        AppColors.brandDark, // dark sage
        AppColors.brandLight, // light sage
        AppColors.info, // blue accent
      ],
      options: AnimatedMeshGradientOptions(
        speed: 3,
        frequency: 2,
        amplitude: 40,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 2. Layered Blob Gradient (no deps — overlapping blurred circles)
// ═══════════════════════════════════════════════════════════════════════════

class _LayeredBlobDemo extends StatefulWidget {
  const _LayeredBlobDemo({super.key});

  @override
  State<_LayeredBlobDemo> createState() => _LayeredBlobDemoState();
}

class _LayeredBlobDemoState extends State<_LayeredBlobDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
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
      builder: (context, _) {
        final t = _ctrl.value * 2 * math.pi;
        return Container(
          color: AppColors.brandDark,
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (final blob in _blobs(t)) blob,
              // Frosted overlay
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
                child: const SizedBox.expand(),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _blobs(double t) {
    const colors = [
      AppColors.brand,
      AppColors.brandLight,
      AppColors.info,
      AppColors.brandDark,
    ];
    const offsets = [
      Offset(0.3, 0.2),
      Offset(0.7, 0.3),
      Offset(0.4, 0.7),
      Offset(0.6, 0.8),
    ];
    const sizes = [0.55, 0.5, 0.45, 0.4];

    return List.generate(colors.length, (i) {
      final dx = offsets[i].dx + 0.1 * math.sin(t + i * 1.5);
      final dy = offsets[i].dy + 0.1 * math.cos(t + i * 1.2);
      return Positioned.fill(
        child: Align(
          alignment: Alignment(dx * 2 - 1, dy * 2 - 1),
          child: Container(
            width: MediaQuery.of(context).size.width * sizes[i],
            height: MediaQuery.of(context).size.width * sizes[i],
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors[i].withValues(alpha: 0.6),
            ),
          ),
        ),
      );
    });
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 3. Animated Linear Gradient (no deps)
// ═══════════════════════════════════════════════════════════════════════════

class _AnimatedLinearDemo extends StatefulWidget {
  const _AnimatedLinearDemo({super.key});

  @override
  State<_AnimatedLinearDemo> createState() => _AnimatedLinearDemoState();
}

class _AnimatedLinearDemoState extends State<_AnimatedLinearDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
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
      builder: (context, _) {
        final angle = _ctrl.value * 2 * math.pi;
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(math.cos(angle), math.sin(angle)),
              end: Alignment(
                math.cos(angle + math.pi),
                math.sin(angle + math.pi),
              ),
              colors: const [
                AppColors.brand,
                AppColors.brandDark,
                AppColors.info,
                AppColors.brandLight,
              ],
              stops: const [0.0, 0.35, 0.65, 1.0],
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 4. Animated Radial Gradient (no deps)
// ═══════════════════════════════════════════════════════════════════════════

class _AnimatedRadialDemo extends StatefulWidget {
  const _AnimatedRadialDemo({super.key});

  @override
  State<_AnimatedRadialDemo> createState() => _AnimatedRadialDemoState();
}

class _AnimatedRadialDemoState extends State<_AnimatedRadialDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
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
      builder: (context, _) {
        final t = _ctrl.value;
        final cx = 0.5 + 0.3 * math.sin(t * 2 * math.pi);
        final cy = 0.5 + 0.3 * math.cos(t * 2 * math.pi * 0.7);
        final radius = 0.8 + 0.3 * math.sin(t * 2 * math.pi * 1.3);

        return Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(cx * 2 - 1, cy * 2 - 1),
              radius: radius,
              colors: const [
                AppColors.brandLight,
                AppColors.brand,
                AppColors.brandDark,
                AppColors.info,
              ],
              stops: const [0.0, 0.3, 0.6, 1.0],
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 5. Animated Sweep Gradient (no deps)
// ═══════════════════════════════════════════════════════════════════════════

class _AnimatedSweepDemo extends StatefulWidget {
  const _AnimatedSweepDemo({super.key});

  @override
  State<_AnimatedSweepDemo> createState() => _AnimatedSweepDemoState();
}

class _AnimatedSweepDemoState extends State<_AnimatedSweepDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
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
      builder: (context, _) {
        final angle = _ctrl.value * 2 * math.pi;
        return Stack(
          fit: StackFit.expand,
          children: [
            // Base sweep
            Transform.rotate(
              angle: angle,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: SweepGradient(
                    center: Alignment.center,
                    colors: [
                      AppColors.brand,
                      AppColors.info,
                      AppColors.brandLight,
                      AppColors.brandDark,
                      AppColors.brand,
                    ],
                  ),
                ),
              ),
            ),
            // Soft overlay to make it less harsh
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: const SizedBox.expand(),
            ),
          ],
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 6. Aurora / Northern Lights (no deps)
// ═══════════════════════════════════════════════════════════════════════════

class _AuroraDemo extends StatefulWidget {
  const _AuroraDemo({super.key});

  @override
  State<_AuroraDemo> createState() => _AuroraDemoState();
}

class _AuroraDemoState extends State<_AuroraDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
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
      builder: (context, _) {
        final t = _ctrl.value * 2 * math.pi;
        return Container(
          color: const Color(0xFF1A2F28), // very dark green-black
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Layer 1 — wide green band
              _AuroraBand(
                t: t,
                color: AppColors.brand.withValues(alpha: 0.4),
                yOffset: 0.3,
                amplitude: 40,
                frequency: 1.5,
                thickness: 200,
              ),
              // Layer 2 — thinner bright brand
              _AuroraBand(
                t: t + 1,
                color: AppColors.brandLight.withValues(alpha: 0.35),
                yOffset: 0.4,
                amplitude: 30,
                frequency: 2.0,
                thickness: 140,
              ),
              // Layer 3 — blue accent
              _AuroraBand(
                t: t + 2.5,
                color: AppColors.info.withValues(alpha: 0.3),
                yOffset: 0.5,
                amplitude: 50,
                frequency: 1.2,
                thickness: 160,
              ),
              // Layer 4 — subtle dark green
              _AuroraBand(
                t: t + 4,
                color: AppColors.brandDark.withValues(alpha: 0.3),
                yOffset: 0.6,
                amplitude: 35,
                frequency: 1.8,
                thickness: 120,
              ),
              // Overall blur to mix
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                child: const SizedBox.expand(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AuroraBand extends StatelessWidget {
  const _AuroraBand({
    required this.t,
    required this.color,
    required this.yOffset,
    required this.amplitude,
    required this.frequency,
    required this.thickness,
  });

  final double t;
  final Color color;
  final double yOffset;
  final double amplitude;
  final double frequency;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _AuroraPainter(
        t: t,
        color: color,
        yOffset: yOffset,
        amplitude: amplitude,
        frequency: frequency,
        thickness: thickness,
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({
    required this.t,
    required this.color,
    required this.yOffset,
    required this.amplitude,
    required this.frequency,
    required this.thickness,
  });

  final double t;
  final Color color;
  final double yOffset;
  final double amplitude;
  final double frequency;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30);

    final path = Path();
    final baseY = size.height * yOffset;

    path.moveTo(0, baseY + amplitude * math.sin(t * frequency));

    for (var x = 0.0; x <= size.width; x += 4) {
      final progress = x / size.width;
      final y =
          baseY +
          amplitude * math.sin(t * frequency + progress * 4 * math.pi) +
          amplitude *
              0.5 *
              math.cos(t * frequency * 0.7 + progress * 2 * math.pi);
      path.lineTo(x, y);
    }

    // Close the band with thickness
    for (var x = size.width; x >= 0; x -= 4) {
      final progress = x / size.width;
      final y =
          baseY +
          thickness +
          amplitude * math.sin(t * frequency * 0.8 + progress * 3 * math.pi) +
          amplitude * 0.3 * math.cos(t * frequency + progress * 5 * math.pi);
      path.lineTo(x, y);
    }

    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.t != t;
}
