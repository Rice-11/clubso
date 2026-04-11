/// CLUBSO Root Application Widget
///
/// This is the root widget that configures the MaterialApp.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/constants.dart';
import 'core/router/router.dart';
import 'core/services/app_messenger_service.dart';
import 'core/theme/theme.dart';

/// Root application widget.
///
/// Configures:
/// - Theme (light/dark)
/// - GoRouter navigation
/// - Debug settings
class ClubsoApp extends ConsumerWidget {
  const ClubsoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      // App identity
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: AppMessengerService.scaffoldMessengerKey,

      // Theme configuration
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,

      // Router configuration
      routerConfig: router,
    );
  }
}
