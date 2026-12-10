/// Pairs a pending event with its venue conflict check result for the UI.
library;

import '../../core/models/event_model.dart';
import 'venue_engine.dart';

class EventWithConflict {
  final EventModel event;
  final ConflictResult conflictResult;

  EventWithConflict({required this.event, required this.conflictResult});

  bool get hasConflict => conflictResult.isConflicting;
  String get conflictMessage => conflictResult.message;

  /// True when the event violates the 15-minute gap rule rather than overlapping directly.
  bool get isBufferConflict =>
      hasConflict &&
      !isVenueLocked &&
      conflictMessage.contains('buffer');

  /// True when the venue is locked for maintenance; takes priority over buffer warnings.
  bool get isVenueLocked =>
      hasConflict && conflictMessage.startsWith('VENUE_LOCKED:');
}
