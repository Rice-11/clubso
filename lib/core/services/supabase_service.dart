/// Shared wrapper for accessing Supabase across the app.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';

abstract final class SupabaseService {
  static bool _initialized = false;

  /// Starts Supabase once (safe to call again; extra calls do nothing).
  static Future<void> initialize() async {
    if (_initialized) return;

    // Save login tokens on the device so the app stays signed in across restarts.
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
      debug: false,
      authOptions: FlutterAuthClientOptions(
        autoRefreshToken: true,
        pkceAsyncStorage: SharedPreferencesGotrueAsyncStorage(),
      ),
    );

    _initialized = true;
  }

  static bool get isInitialized => _initialized;

  /// Returns the Supabase client, or throws if [initialize] has not run yet.
  static SupabaseClient get client {
    if (!_initialized) {
      throw StateError(
        'SupabaseService not initialized. Call SupabaseService.initialize() first.',
      );
    }
    return Supabase.instance.client;
  }

  static GoTrueClient get auth => client.auth;

  /// Current signed-in user, or null if signed out or not started yet.
  static User? get currentUser {
    if (!_initialized) return null;
    return auth.currentUser;
  }

  /// True when a user is signed in (false if Supabase has not started yet).
  static bool get isAuthenticated {
    if (!_initialized) return false;
    return currentUser != null;
  }

  static SupabaseQueryBuilder from(String table) => client.from(table);

  static SupabaseStorageClient get storage => client.storage;

  static RealtimeClient get realtime => client.realtime;

  static FunctionsClient get functions => client.functions;

  static Future<void> signOut() async {
    await auth.signOut();
  }
}
