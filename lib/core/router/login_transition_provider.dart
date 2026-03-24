import 'dart:ui' show Offset;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the global screen position of the login button's centre.
///
/// Set by the login screen just before it unblocks GoRouter navigation;
/// read by [app_router.dart]'s [StatefulShellRoute] pageBuilder to drive
/// the radial reveal transition.  Cleared once the transition completes.
///
/// When null → [NoTransitionPage] (all other navigations to the shell).
/// When non-null → [CustomTransitionPage] with a [ShaderMask] radial wipe.
final loginTransitionOriginProvider =
    NotifierProvider<_OriginNotifier, Offset?>(_OriginNotifier.new);

class _OriginNotifier extends Notifier<Offset?> {
  @override
  Offset? build() => null;

  // ignore: use_setters_to_change_properties
  void set(Offset? value) => state = value;
}
