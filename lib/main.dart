/// CLUBSO Application Entry Point
///
/// Initializes Flutter bindings and immediately runs the app.
/// Supabase is initialized asynchronously inside AppSplashScreen so
/// the user sees the UI within ~1–2 seconds instead of waiting for a
/// 6–10 second network handshake before `runApp()` is ever called.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

/// Main entry point.
///
/// Initializes:
/// 1. Flutter bindings
/// 2. Runs app immediately — Supabase init happens inside AppSplashScreen
///
/// WHY: `await Supabase.initialize()` was blocking the main isolate for
/// 6–10 seconds before `runApp()` was ever called, leaving users staring
/// at a blank white page. Moving init to the splash screen lets Flutter
/// paint the Login-preamble UI within ~1–2 seconds.
Future<void> main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // ⚡ Run app immediately — no blocking awaits before this line.
  // Supabase is initialized asynchronously inside AppSplashScreen.
  runApp(const ProviderScope(child: ClubsoApp()));
}
