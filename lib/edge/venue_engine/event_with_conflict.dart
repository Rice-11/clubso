/// Event enriched with conflict detection results.
///
/// Tier 2 Logic - wraps [EventModel] with [ConflictResult] from the engine.
library;

import '../../core/models/event_model.dart';
import 'venue_engine.dart';

/// An [EventModel] paired with the result of running it through the
/// [ConflictEngine].
///
/// The UI layer consumes this directly — it never needs to call the engine
/// itself.
class EventWithConflict {
  /// The original pending event.
  final EventModel event;

  /// Result from [ConflictEngine.checkConflict].
  final ConflictResult conflictResult;

  EventWithConflict({required this.event, required this.conflictResult});

  /// Whether this event has a scheduling conflict.
  bool get hasConflict => conflictResult.isConflicting;

  /// Human-readable conflict (or success) message.
  String get conflictMessage => conflictResult.message;

  /// Whether the conflict is specifically a 15-minute buffer violation
  /// (as opposed to a direct time overlap).
  bool get isBufferConflict =>
      hasConflict && conflictMessage.contains('buffer');
}
