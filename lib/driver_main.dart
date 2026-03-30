/// Driver entrypoint for flutter_driver integration tests.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_driver/driver_extension.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/router/router.dart';
import 'core/services/supabase_service.dart';

late final ProviderContainer _container;

Future<void> main() async {
  enableFlutterDriverExtension(handler: (data) async {
    if (data == null) return 'no-op';
    try {
      final cmd = jsonDecode(data) as Map<String, dynamic>;
      if (cmd['action'] == 'navigate') {
        final path = cmd['path'] as String;
        final router = _container.read(routerProvider);
        router.go(path);
        return 'ok:$path';
      }
    } catch (e) {
      return 'error: $e';
    }
    return 'unknown';
  });

  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();

  _container = ProviderContainer();

  runApp(UncontrolledProviderScope(
    container: _container,
    child: const ClubsoApp(),
  ));
}
