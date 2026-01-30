/// CLUBSO Application Entry Point
///
/// This is the main entry point for the CLUBSO app.
/// Initializes services and runs the app.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/services/services.dart';

/// Main entry point.
///
/// Initializes:
/// 1. Flutter bindings
/// 2. Supabase client
/// 3. App with Riverpod
Future<void> main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await SupabaseService.initialize();

  // Run app with Riverpod
  runApp(const ProviderScope(child: ClubsoApp()));
}
