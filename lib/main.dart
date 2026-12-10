/// Starts the CLUBSO app after setting up Flutter and Supabase.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/services/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Ignore a known Flutter Web bug where trackpad scroll events trigger a crash.
  if (kIsWeb) {
    FlutterError.onError = (FlutterErrorDetails details) {
      final exception = details.exception;
      if (exception is AssertionError &&
          exception.message?.toString().contains('PointerDeviceKind.trackpad') ==
              true) {
        return;
      }
      FlutterError.presentError(details);
    };
  }

  // Start Supabase before runApp because the router reads auth state right away.
  await SupabaseService.initialize();

  runApp(const ProviderScope(child: ClubsoApp()));
}
