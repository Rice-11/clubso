import 'package:flutter_riverpod/flutter_riverpod.dart';

class DevToolsNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// Turns dev tools on or off while the app is open (swipe left on the login mascot to toggle).
final devToolsEnabledProvider =
    NotifierProvider<DevToolsNotifier, bool>(DevToolsNotifier.new);
