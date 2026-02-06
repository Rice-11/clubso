# Badges Specification

> **Module**: Badges Domain  
> **Status**: Final  
> **Last Updated**: 2026-02-04

---

## 1. Overview

Badges reward student engagement and achievement. They are earned automatically based on activities and can be showcased on profiles.

### Entities Involved
| Entity | Purpose |
|--------|---------|
| **Badge** | Definition of an achievement |
| **BadgeType** | Category/icon grouping for badges |
| **EarnedBadge** | Record of a student earning a badge |

### Badge Source Types
| Source | Description |
|--------|-------------|
| `event` | Attendance/participation in events |
| `committee` | Active committee membership |
| `club` | Club-related achievements |
| `system` | Auto-awarded milestones |

---

## 2. Badge Types

### 2.1 MVP Badge Catalog (7 Badges)

| Badge | Description | Stackable | Trigger |
|-------|-------------|-----------|---------|
| **Event Participant** | Attended an event | ✅ Yes | Check-in at any event |
| **Volunteer Hero** | Completed volunteer work | ✅ Yes | Presence marked at volunteer event |
| **Early Bird** | First 10 to register | ❌ No | Registration within first 10 |
| **Club Explorer** | Joined 3+ clubs | ❌ No | 3rd club membership |
| **Social Butterfly** | Attended events from 5+ different clubs | ❌ No | 5th unique club event |
| **Committee Member** | Active committee role | ❌ No | Promoted to committee+ |
| **Event Organizer** | Created & completed an event | ✅ Yes | Event marked complete as leader |

### 2.2 Phase 2 Badges
| Badge | Description |
|-------|-------------|
| Perfect Attendance | Attended all club events in a semester |
| Freshman Star | Completed 5 events in first semester |
| Custom Club Badges | Within management-defined templates |

### 2.3 Stackable vs Non-Stackable

| Type | Behavior |
|------|----------|
| **Stackable** | Count increments each time (e.g., "×10 Events") |
| **Non-Stackable** | Earned once, displayed as achievement |

---

## 3. Earning Conditions

### 3.1 App-Side Real-Time Triggers

Badges awarded by **app/backend service** at action completion (not Supabase triggers).

| Action Point | Badges Checked |
|--------------|----------------|
| After event check-in | Event Participant, Early Bird, Social Butterfly |
| After volunteer presence marked | Volunteer Hero |
| After club membership created | Club Explorer |
| After role promotion | Committee Member |
| After event completion | Event Organizer |

### 3.2 Implementation Pattern

```dart
// In repository after successful action
Future<void> checkInStudent(String eventId, String studentId) async {
  await _updateRegistration(eventId, studentId, 'attended');
  
  // Award badge via BadgeService (app-side logic)
  await _badgeService.awardBadge(
    studentId: studentId,
    badgeType: BadgeType.eventParticipant,
    sourceId: eventId,
  );
}
```

---

## 4. Student Functionalities

### 4.1 View My Badges

| Item | Description |
|------|-------------|
| **Trigger** | Profile → My Badges |
| **UI** | Badge grid, Count for stackable, Details on tap |

### 4.2 Manage Badge Display

| Item | Description |
|------|-------------|
| **Showcase** | Select up to 3 badges for profile |
| **Hide/Show** | Toggle visibility of individual badges |

### 4.3 View Badge Details

| Item | Description |
|------|-------------|
| **Trigger** | Tap on a badge |
| **UI** | Bottom sheet with name, description, count, date, source |

---

## 5. Notifications

| Trigger | Notification |
|---------|--------------|
| First time earning | "🏆 New Badge! You earned [Name]" |
| Milestones (5, 10, 25, 50, 100) | "🎉 [Name] ×10! Keep it up!" |

---

## 6. Profile Display

| Profile | Shown |
|---------|-------|
| Own | 3 showcase + "View All" link |
| Others | 3 showcase only (hidden badges not visible) |

---

## 7. Business Rules

| ID | Rule |
|----|------|
| B1 | Maximum 3 showcase badges |
| B2 | Hidden badges still count for stats |
| B3 | First-time badge always notifies |
| B4 | Stackable milestones: 5, 10, 25, 50, 100 |
| B5 | Badges awarded automatically via app-side logic |
| B6 | Badge icons stored in BadgeType lookup |
| B7 | EarnedBadge tracks source (event/club/system) |

---

## 8. Resolved Questions

| Question | Resolution |
|----------|------------|
| Custom Club Badges | Yes, within **management-defined templates** |
| Leaderboard | **No** |
| Badge Expiry | **No** - permanent |

---

*Document finalized.*
