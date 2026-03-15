import 'package:flutter_riverpod/flutter_riverpod.dart';

class DevToolsNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// Runtime toggle for dev tools. Activate by swiping left on the mascot on
/// the login screen. Resets to false on app restart — never persisted.
final devToolsEnabledProvider =
    NotifierProvider<DevToolsNotifier, bool>(DevToolsNotifier.new);
