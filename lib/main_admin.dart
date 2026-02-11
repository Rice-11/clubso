/// CLUBSO Admin Dashboard Entry Point.
///
/// Separate entry point for the admin dashboard application.
/// Initializes Supabase and runs the admin app with Riverpod.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/services/supabase_service.dart';
import 'package:clubso/features/shared/auth/screens/login_screen.dart';

/// Main entry point for admin dashboard.
Future<void> main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  try {
    await SupabaseService.initialize();
    debugPrint('✅ Supabase initialized.');
  } catch (e) {
    debugPrint('❌ Supabase Initialization Failed: $e');
    return;
  }

  // Run app with Riverpod
  runApp(const ProviderScope(child: AdminApp()));
}

/// Admin Portal Application.
class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ClubSo Admin Portal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
