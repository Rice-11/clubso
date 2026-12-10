import 'dart:ui' show Offset;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Stores the login button's center so the home screen can reveal outward from it (null = no animation).
final loginTransitionOriginProvider =
    NotifierProvider<_OriginNotifier, Offset?>(_OriginNotifier.new);

class _OriginNotifier extends Notifier<Offset?> {
  @override
  Offset? build() => null;

  // ignore: use_setters_to_change_properties
  void set(Offset? value) => state = value;
}
