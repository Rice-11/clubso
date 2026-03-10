/// Notification preferences state management.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────
// State
// ─────────────────────────────────────────

class NotificationPrefsState {
  const NotificationPrefsState({
    this.eventReminders = true,
    this.applicationUpdates = true,
    this.waitlistPromotions = true,
    this.badgeEarned = true,
    this.clubAnnouncements = true,
    // Emergency alerts are always ON — not user-configurable (C19).
    this.isLoading = false,
  });

  final bool eventReminders;
  final bool applicationUpdates;
  final bool waitlistPromotions;
  final bool badgeEarned;
  final bool clubAnnouncements;

  /// Always true — cannot be disabled per spec C19.
  bool get emergencyAlerts => true;

  final bool isLoading;

  NotificationPrefsState copyWith({
    bool? eventReminders,
    bool? applicationUpdates,
    bool? waitlistPromotions,
    bool? badgeEarned,
    bool? clubAnnouncements,
    bool? isLoading,
  }) {
    return NotificationPrefsState(
      eventReminders: eventReminders ?? this.eventReminders,
      applicationUpdates: applicationUpdates ?? this.applicationUpdates,
      waitlistPromotions: waitlistPromotions ?? this.waitlistPromotions,
      badgeEarned: badgeEarned ?? this.badgeEarned,
      clubAnnouncements: clubAnnouncements ?? this.clubAnnouncements,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// ─────────────────────────────────────────
// Keys
// ─────────────────────────────────────────

abstract final class _Keys {
  static const eventReminders = 'notif_event_reminders';
  static const applicationUpdates = 'notif_application_updates';
  static const waitlistPromotions = 'notif_waitlist_promotions';
  static const badgeEarned = 'notif_badge_earned';
  static const clubAnnouncements = 'notif_club_announcements';
  // No key for emergencyAlerts — always ON, never persisted as togglable.
}

// ─────────────────────────────────────────
// Provider
// ─────────────────────────────────────────

final notificationPrefsProvider =
    NotifierProvider<NotificationPrefsNotifier, NotificationPrefsState>(
      NotificationPrefsNotifier.new,
    );

class NotificationPrefsNotifier extends Notifier<NotificationPrefsState> {
  @override
  NotificationPrefsState build() {
    Future.microtask(_load);
    return const NotificationPrefsState();
  }

  Future<void> _load() async {
    state = state.copyWith(isLoading: true);
    final prefs = await SharedPreferences.getInstance();
    state = NotificationPrefsState(
      eventReminders: prefs.getBool(_Keys.eventReminders) ?? true,
      applicationUpdates: prefs.getBool(_Keys.applicationUpdates) ?? true,
      waitlistPromotions: prefs.getBool(_Keys.waitlistPromotions) ?? true,
      badgeEarned: prefs.getBool(_Keys.badgeEarned) ?? true,
      clubAnnouncements: prefs.getBool(_Keys.clubAnnouncements) ?? true,
    );
  }

  Future<void> toggle({
    bool? eventReminders,
    bool? applicationUpdates,
    bool? waitlistPromotions,
    bool? badgeEarned,
    bool? clubAnnouncements,
  }) async {
    state = state.copyWith(
      eventReminders: eventReminders,
      applicationUpdates: applicationUpdates,
      waitlistPromotions: waitlistPromotions,
      badgeEarned: badgeEarned,
      clubAnnouncements: clubAnnouncements,
    );

    final prefs = await SharedPreferences.getInstance();
    if (eventReminders != null) {
      await prefs.setBool(_Keys.eventReminders, eventReminders);
    }
    if (applicationUpdates != null) {
      await prefs.setBool(_Keys.applicationUpdates, applicationUpdates);
    }
    if (waitlistPromotions != null) {
      await prefs.setBool(_Keys.waitlistPromotions, waitlistPromotions);
    }
    if (badgeEarned != null) {
      await prefs.setBool(_Keys.badgeEarned, badgeEarned);
    }
    if (clubAnnouncements != null) {
      await prefs.setBool(_Keys.clubAnnouncements, clubAnnouncements);
    }
  }
}
