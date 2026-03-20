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

  /// Whether this event has any conflict (scheduling or lockdown).
  bool get hasConflict => conflictResult.isConflicting;

  /// Human-readable conflict (or success) message.
  String get conflictMessage => conflictResult.message;

  /// Whether the conflict is specifically a 15-minute buffer violation
  /// (as opposed to a direct time overlap or venue lockdown).
  bool get isBufferConflict =>
      hasConflict &&
      !isVenueLocked &&
      conflictMessage.contains('buffer');

  /// Whether the conflict is because the requested venue is currently
  /// under maintenance lockdown (set by [ConflictResult.venueLocked]).
  ///
  /// Takes priority over [isBufferConflict] in the UI rendering chain.
  bool get isVenueLocked =>
      hasConflict && conflictMessage.startsWith('VENUE_LOCKED:');
}
