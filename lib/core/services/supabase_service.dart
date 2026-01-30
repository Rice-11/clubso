/// Supabase client service for CLUBSO.
///
/// Provides a singleton wrapper around the Supabase client.
/// Initialize once in main.dart, then access via [SupabaseService.client].
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';

/// Singleton service for Supabase client access.
///
/// Usage:
/// ```dart
/// // In main.dart:
/// await SupabaseService.initialize();
///
/// // Anywhere in app:
/// final user = SupabaseService.auth.currentUser;
/// final data = await SupabaseService.from('profile').select();
/// ```
abstract final class SupabaseService {
  static bool _initialized = false;

  /// Initializes the Supabase client.
  ///
  /// Must be called once in main.dart before runApp().
  /// Throws if called more than once.
  static Future<void> initialize() async {
    if (_initialized) {
      throw StateError('SupabaseService already initialized');
    }

    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
      // Enable debug logging in development
      debug: false,
    );

    _initialized = true;
  }

  /// Returns whether the service has been initialized.
  static bool get isInitialized => _initialized;

  /// The Supabase client instance.
  ///
  /// Throws [StateError] if accessed before [initialize].
  static SupabaseClient get client {
    if (!_initialized) {
      throw StateError(
        'SupabaseService not initialized. Call SupabaseService.initialize() first.',
      );
    }
    return Supabase.instance.client;
  }

  /// Shortcut to the Supabase auth client.
  static GoTrueClient get auth => client.auth;

  /// The currently signed-in user, or null if not authenticated.
  static User? get currentUser => auth.currentUser;

  /// Whether a user is currently signed in.
  static bool get isAuthenticated => currentUser != null;

  /// Shortcut to query a table.
  ///
  /// Usage:
  /// ```dart
  /// final profiles = await SupabaseService.from(Tables.profile).select();
  /// ```
  static SupabaseQueryBuilder from(String table) => client.from(table);

  /// Shortcut to the Supabase storage client.
  static SupabaseStorageClient get storage => client.storage;

  /// Shortcut to the Supabase realtime client.
  static RealtimeClient get realtime => client.realtime;

  /// Shortcut to the functions client.
  static FunctionsClient get functions => client.functions;

  /// Signs out the current user.
  static Future<void> signOut() async {
    await auth.signOut();
  }
}
