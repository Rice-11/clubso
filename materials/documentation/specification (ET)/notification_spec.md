# Notification Module Specification

> **Module**: Notification Domain  
> **Status**: Draft v1.0  
> **Last Updated**: 2026-02-05

---

## 1. Overview

The Notification module handles in-app notifications for events, applications, badges, and system alerts.

> **Note**: Notification **preferences** are documented in [user_management_spec.md §2.11](file:///Users/sply/Dev/Final%20Year%20Project/fnypj_clubso/materials/documentation/specification%20(ET)/user_management_spec.md). This spec focuses on **triggers and delivery**.

### Entities Involved
| Entity | Role |
|--------|------|
| **Notification** | Notification content and type |
| **NotificationRecipient** | Delivery tracking per user |

---

## 2. Notification Types

| Type | Trigger | Timing |
|------|---------|--------|
| `event_reminder` | User registered for event | 24h before + 1h before |
| `event_cancelled` | Leader cancels event | Immediate |
| `event_delayed` | Leader updates event time | Immediate |
| `application_approved` | Leader approves application | Immediate |
| `application_rejected` | Leader rejects application | Immediate |
| `waitlist_promotion` | Spot opens, user promoted | Immediate |
| `badge_earned` | User earns badge | Immediate |
| `announcement_posted` | Club posts public announcement | Immediate |
| `emergency_alert` | Admin activates kill-switch | Immediate (🔒 cannot disable) |

---

## 3. Student Functionalities

### 3.1 Receive Notifications

| Item | Description |
|------|-------------|
| **Delivery Method 1** | System notification bar (standard OS notifications) |
| **Delivery Method 2** | Home screen bell icon with badge count |
| **Delivery Method 3** | Dedicated Notifications page (full history) |

### 3.2 View Notification Center

| Item | Description |
|------|-------------|
| **Location** | Profile tab → Notifications |
| **Trigger** | User taps notification bell icon OR navigates to Profile → Notifications |
| **Content** | List of all notifications (newest first) |
| **UI Elements** | Title, body, timestamp, read/unread indicator |

### 3.3 Mark as Read

| Item | Description |
|------|-------------|
| **Trigger** | User taps notification OR opens notification center |
| **Effect** | `isRead = true`, badge count decrements |

### 3.4 Tap to Navigate

| Notification Type | Navigates To |
|-------------------|--------------|
| `event_reminder` | Event Detail |
| `event_cancelled` | Event Detail (shows cancelled status) |
| `application_approved` | Club Detail |
| `application_rejected` | Application status screen |
| `waitlist_promotion` | Event Detail |
| `badge_earned` | My Badges screen |
| `announcement_posted` | Post Detail |
| `emergency_alert` | Emergency info screen |

---

## 4. Event Reminder Logic

### 4.1 Reminder Schedule

| Time Before Event | Action |
|-------------------|--------|
| 24 hours | Send reminder if preferences allow |
| 1 hour | Send reminder if preferences allow |

### 4.2 Scheduling Flow
```
1. User registers for event
2. System schedules 2 reminders (24h, 1h before start)
3. If user cancels registration → reminders cancelled
4. If event cancelled → reminders cancelled, cancellation sent
```

---

## 5. Emergency Alerts

| Item | Description |
|------|-------------|
| **Trigger** | Admin activates kill-switch in SystemSettings |
| **Visibility** | 🔒 **Cannot be disabled** in preferences |
| **Content** | `emergencyMessage` from SystemSettings |
| **UI** | Full-screen modal on app open |

### Emergency Flow
```
1. Admin toggles isEmergency = true
2. System broadcasts to ALL university students
3. App shows emergency modal on next open
4. Modal must be dismissed to continue
```

---

## 6. Leader/Admin Functionalities

### 6.1 Send Event Notification (Leader)

| Item | Description |
|------|-------------|
| **Trigger** | Leader opens event management |
| **Targets** | Registered attendees for that event |
| **Use Case** | "Meet at [location] when you first arrive" |
| **Content** | Custom message (max 255 chars) |

### 6.2 Send Broadcast (Admin)

| Item | Description |
|------|-------------|
| **Trigger** | Admin opens broadcast panel |
| **Targets** | All students, specific club, specific event attendees |
| **Content** | Custom title + body |

### 6.3 Trigger Emergency Alert (Admin)

| Item | Description |
|------|-------------|
| **Trigger** | Admin toggles kill-switch |
| **Effect** | All students receive emergency notification |

---

## 7. Business Rules Summary

| ID | Rule |
|----|------|
| N1 | Event reminders sent at **24h** and **1h** before |
| N2 | Reminders cancelled if registration cancelled |
| N3 | Emergency alerts **cannot be disabled** |
| N4 | Notifications stored for **30 days** |
| N5 | Unread badge shows count (max display: 99+) |
| N6 | Tap notification → navigate to relevant screen |
| N7 | Notification body max **255 characters** |
| N8 | Notifications only sent during **operation hours (8am - 9pm)** |
| N9 | Reminders are **fixed** (not user-configurable) |

---

## 8. Notification Data Schema

```dart
Notification {
  id: UUID
  type: NotificationType
  title: String
  body: String
  data: JSON?  // e.g., { eventId: "...", clubId: "..." }
  createdAt: DateTime
}

NotificationRecipient {
  id: UUID
  notificationId: UUID (FK)
  profileId: UUID (FK)
  isRead: Boolean
  readAt: DateTime?
  sentAt: DateTime
}
```

---

## 9. Resolved Questions

| Question | Resolution |
|----------|------------|
| Email/SMS/external push? | ❌ In-app + notification bar only |
| How long to store notifications? | 30 days |
| Can users delete notifications? | ❌ No - auto-expire after 30 days |
| Notification grouping? | Future enhancement |
| Do Not Disturb? | ✅ System-wide: 8am-9pm operation hours only |
| Configurable reminders? | ❌ Fixed at 24h + 1h |
| Max body length? | 255 characters |

---

*Updated per user feedback - 2026-02-05*
