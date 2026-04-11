/// App-wide scaffold messenger service.
library;

import 'package:flutter/material.dart';

abstract class AppMessengerService {
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static void showSnackBar(SnackBar snackBar) {
    final messenger = scaffoldMessengerKey.currentState;
    if (messenger == null) return;
    messenger.showSnackBar(snackBar);
  }
}
