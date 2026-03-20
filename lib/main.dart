/// CLUBSO Application Entry Point
///
/// Initializes Flutter bindings, awaits Supabase initialization, then
/// runs the app. Supabase MUST be initialized before runApp() because
/// the routerProvider synchronously accesses SupabaseService.auth (via
/// AuthRepository.authStateChanges) during its first build — accessing
/// the client before initialization throws a fatal StateError.
///
/// The AppSplashScreen still shows a branded loading indicator after
/// runApp(); it skips re-initialization (idempotent) and navigates forward.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/services/supabase_service.dart';

/// Main entry point.
///
/// Initialization order (strict):
/// 1. Flutter bindings
/// 2. Supabase client (must complete before runApp)
/// 3. runApp — ProviderScope + ClubsoApp
Future<void> main() async {
  // Step 1: Flutter engine bindings must be ready before any plugin/service.
  WidgetsFlutterBinding.ensureInitialized();

  // Step 2: Supabase must be fully initialized before runApp() is called.
  // The routerProvider accesses SupabaseService.auth synchronously during
  // its first build (to subscribe to authStateChanges). If Supabase is not
  // ready at that point, SupabaseService.client throws a fatal StateError.
  await SupabaseService.initialize();

  // Step 3: App is safe to run — all services are ready.
  runApp(const ProviderScope(child: ClubsoApp()));
}
