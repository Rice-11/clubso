/// Loading screen shown while the app connects to Supabase at startup.
/// Once ready, the router automatically moves the user to login or home.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:clubso/core/router/route_names.dart';
import 'package:clubso/core/services/supabase_service.dart';
import 'package:clubso/features/shared/auth/providers/auth_providers.dart';

class AppSplashScreen extends ConsumerStatefulWidget {
  const AppSplashScreen({super.key});

  @override
  ConsumerState<AppSplashScreen> createState() => _AppSplashScreenState();
}

class _AppSplashScreenState extends ConsumerState<AppSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;
  String _statusText = 'Starting up...';

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Wait until the first frame draws before starting setup so the logo appears right away.
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  Future<void> _initialize() async {
    try {
      // Connect to Supabase here instead of before runApp() so the screen appears right away.
      if (!SupabaseService.isInitialized) {
        _setStatus('Connecting to server...');
        await SupabaseService.initialize();
        // Tell the router that Supabase is ready so it can start listening for sign-ins.
        if (mounted) {
          ref.read(supabaseReadyProvider.notifier).set(true);
        }
      }

      // Go to home; the router automatically redirects signed-out users to login.
      if (mounted) {
        context.go(RoutePaths.home);
      }
    } catch (e) {
      // If setup fails, pause briefly and continue so individual screens can show errors.
      if (mounted) {
        _setStatus('Connection issue - retrying...');
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) context.go(RoutePaths.home);
      }
    }
  }

  void _setStatus(String text) {
    if (mounted) setState(() => _statusText = text);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: _pulseAnim,
              child: Icon(
                Icons.hub_rounded,
                size: 72,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'CLUBSO',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.primary,
                    letterSpacing: 4,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              _statusText,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface.withValues(alpha: 0.55),
                  ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: 160,
              child: LinearProgressIndicator(
                borderRadius: BorderRadius.circular(4),
                color: scheme.primary,
                backgroundColor: scheme.primary.withValues(alpha: 0.15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
