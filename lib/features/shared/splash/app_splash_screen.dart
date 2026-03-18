/// CLUBSO App Splash Screen — Async Bootstrap Gate.
///
/// This widget is shown as the `initialLocation` of the router while
/// the app performs its one-time async initialization work:
///   1. Supabase client initialization (network handshake)
///   2. GovernanceService first-fetch (system_settings table)
///
/// Because `runApp()` is now called immediately in `main()`, Flutter
/// can paint this screen in ~1–2 seconds. The user sees a branded
/// loading indicator instead of a blank white page.
///
/// On completion the router redirects automatically to `/admin-login`
/// (web) or `/` (mobile) based on the normal auth redirect logic.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:clubso/core/router/route_names.dart';
import 'package:clubso/core/services/supabase_service.dart';
import 'package:clubso/features/shared/auth/providers/auth_providers.dart';

/// Splash screen that initializes Supabase then navigates forward.
///
/// The `AppSplashScreen` owns the async work that previously blocked
/// `main()`. It calls [SupabaseService.initialize()] inside its
/// [initState], then navigates via GoRouter once done.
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

    // Subtle pulsing animation for the logo
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Kick off async initialization *after* the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  Future<void> _initialize() async {
    try {
      // ── Step 1: Supabase client ─────────────────────────────────
      // This was previously blocking main() for 6–10 seconds.
      // Now it runs here, with the UI already visible.
      if (!SupabaseService.isInitialized) {
        _setStatus('Connecting to server...');
        await SupabaseService.initialize();
        // Signal routerProvider to wire up the real auth-state subscription.
        if (mounted) {
          ref.read(supabaseReadyProvider.notifier).set(true);
        }
      }

      // ── Step 2: Navigate forward ────────────────────────────────
      // The router's redirect logic will take over from here:
      //   - unauthenticated web → /admin-login
      //   - authenticated web   → /admin
      //   - mobile              → /
      if (mounted) {
        context.go(RoutePaths.home);
      }
    } catch (e) {
      // If Supabase init fails, show a retry message.
      // The app will still navigate forward; Supabase errors will
      // surface at the query level with proper UI feedback.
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
            // Pulsing logo icon
            ScaleTransition(
              scale: _pulseAnim,
              child: Icon(
                Icons.hub_rounded,
                size: 72,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 24),

            // App name
            Text(
              'CLUBSO',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.primary,
                    letterSpacing: 4,
                  ),
            ),
            const SizedBox(height: 8),

            // Status text
            Text(
              _statusText,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface.withValues(alpha: 0.55),
                  ),
            ),
            const SizedBox(height: 32),

            // Progress indicator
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
