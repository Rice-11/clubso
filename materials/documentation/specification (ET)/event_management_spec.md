# Event Management Specification

> **Module**: Event Domain  
> **Status**: Draft for Review  
> **Last Updated**: 2026-01-29

---

## 1. Overview

Event Management covers how students discover and attend events, and how club leaders create and manage them.

### Entities Involved
| Entity | Purpose |
|--------|---------|
| **Event** | Activity hosted by a club |
| **EventRegistration** | Student's registration for an event |
| **Venue** | Physical location for events |
| **VenueBooking** | Venue reservation request |

### Event Types
| Type | Description | Check-in Method |
|------|-------------|-----------------|
| `event` | Regular event | QR code scan (leader scans student) |
| `volunteer` | Volunteer opportunity | Manual presence marking |

### Event Status Lifecycle
```
draft → pending_approval → approved → published → [delayed] → completed
                                   ↘ cancelled
```

---

## 2. Student Functionalities

### 2.1 Discover Events

| Item | Description |
|------|-------------|
| **Trigger** | User navigates to Discovery tab → Events sub-tab |
| **UI Elements** | Tab toggle (Clubs / **Events**), Search, Filters, Event cards |

> **Note**: Discovery tab combines both Clubs and Events (from Club Management spec).

#### Event Card Display
| Field | Shown |
|-------|-------|
| Image | ✅ |
| Title | ✅ |
| Club name | ✅ |
| Date/Time | ✅ |
| Spots remaining | ✅ |
| Registration status | ✅ (if registered/waitlisted) |

#### Filtering Options
| Filter | Options |
|--------|---------|
| Category | Academic, Sports, Social, etc. |
| Date | Today, This Week, This Month, Custom |
| Status | Open, Full, My Events |
| Type | Events, Volunteer |

#### AI Chatbot Integration
| Action | Behavior |
|--------|----------|
| Pull down to refresh | Reveals AI chatbot |
| Chatbot purpose | Help find events based on interests/schedule |

---

### 2.2 View Event Details

| Item | Description |
|------|-------------|
| **Trigger** | User taps on an event card |
| **UI Elements** | Event banner, Description, Club info, Date/Time, Venue, Capacity, Register button |

> **Offline Support**: Registered events are cached locally so students can view details without internet connection.

#### Displayed Information
| Section | Visibility |
|---------|------------|
| Event info | Public |
| Club hosting | Public (tap to view club) |
| Venue/Location | Public |
| Registered count / Capacity | Public |
| Participant list | **Toggleable** - Student chooses to show/hide themselves |
| MomentBucket photos | **During + 24 hours after event** |

---

### 2.3 Register for Event

| Item | Description |
|------|-------------|
| **Trigger** | User taps "Register" on event details |
| **UI Elements** | Confirmation dialog |

#### Flow
```
1. User taps "Register"
2. System checks for time conflicts
3. System checks capacity
   └─ If capacity available → status = "registered"
   └─ If full → status = "waitlisted", position assigned
4. EventRegistration created
5. Confirmation shown
6. Notification sent (confirmation or waitlist position)
```

#### Success Conditions
- Event status is `published`.
- Registration deadline not passed.
- User not already registered.
- No time conflict with other registered events.

#### Failure Conditions
| Condition | Message |
|-----------|---------|
| Already registered | "You are already registered for this event." |
| Registration closed | "Registration for this event has closed." |
| Time conflict | "This event conflicts with X other event(s). Register anyway?" |

#### Business Rules
- `[E1]` Time conflicts show **warning** but don't block registration.
- `[E2]` Waitlist auto-promotes when spots open (FIFO).
- `[E3]` Waitlist promotion sends notification.

---

### 2.4 View My Events

| Item | Description |
|------|-------------|
| **Trigger** | User navigates to Profile → My Events |
| **UI Elements** | Tabs: Upcoming, Past, Waitlisted |

#### Upcoming Events
| Field | Shown |
|-------|-------|
| Event title/image | ✅ |
| Date/Time | ✅ |
| Club name | ✅ |
| My QR code (for check-in) | ✅ |
| Cancel button | ✅ |

---

### 2.5 Cancel Registration

| Item | Description |
|------|-------------|
| **Trigger** | User taps "Cancel" on a registered OR waitlisted event |
| **UI Elements** | Confirmation dialog |

#### Flow
```
1. User taps "Cancel Registration"
2. Confirmation: "Are you sure you want to cancel?"
3. User confirms
4. Registration status → "cancelled"
5. If waitlist exists → first waitlisted user promoted
6. Success message shown
```

#### Business Rules
- `[E4]` Cannot cancel after event has started.
- `[E5]` Cancellation auto-promotes waitlist (first-in-first-out).

---

### 2.6 Event Check-In (Student Side)

| Item | Description |
|------|-------------|
| **Trigger** | Student attends event |
| **Process** | Leader scans student's Digital ID QR code |
| **Student Action** | Display Digital ID QR from Profile → Digital ID |

#### Flow
```
1. Student opens Digital ID
2. Leader scans QR with check-in scanner
3. System validates registration
4. Registration status → "attended"
5. Student receives confirmation notification
```

#### Business Rules
- `[E6]` QR uses **CLUBSO signature prefix** (`clubso://student/{id}`) to validate authenticity.
- `[E7]` Check-in only available during event window (+/- 30 min buffer).

> ⚠️ **Impersonation Policy**: Students found using another student's QR code will face severe disciplinary action.

#### Check-In Dispute Flow
```
1. Student receives check-in notification
2. If NOT them → Tap "I didn't attend this"
3. Report sent to club leaders + admin
4. Check-in flagged for review
```

---

### 2.7 View Event MomentBucket

| Item | Description |
|------|-------------|
| **Trigger** | User views past event they attended |
| **UI Elements** | Photo gallery of event photos |

#### Business Rules
- `[E8]` Only visible to registered/attended students.
- `[E9]` MomentBucket must be enabled by leader.

---

## 3. Leader Functionalities

> **Who can manage events?** Leaders (committee+) of the hosting club  
> **Note**: University Management can also create events via Admin Portal (out of scope for mobile app).

### 3.1 Create Event

| Item | Description |
|------|-------------|
| **Trigger** | Leader navigates to Club Management → Create Event |
| **UI Elements** | Multi-step form |

#### Event Creation Form
| Step | Fields |
|------|--------|
| 1. Basic Info | Title, Description, Image, Category |
| 2. Type | Event or Volunteer |
| 3. Schedule | Start Date/Time, End Date/Time, Registration Deadline |
| 4. Capacity | Max Capacity, Min Capacity (optional) |
| 5. Venue | Select specific venue OR request venue type |
| 6. **Event Agenda** | Breakdown of activities with time allocations |
| 7. Options | Enable MomentBucket (only if check-in enabled), Require Check-in |
| 8. Review | Preview and Submit |

#### Event Agenda Example
```
0:00-0:10  - Ice Breaking & Introduction
0:10-0:50  - Split into groups, topic discussion
0:50-1:00  - Break
1:00-1:40  - Group debate session
1:40-2:00  - Wrap up & closing remarks
```

#### Flow
```
1. Leader fills form
2. Taps "Submit for Approval"
3. Event status → "pending_approval"
4. VenueBooking created (if venue requested)
5. Notification sent to Admins
6. Admin reviews and approves/rejects
7. If approved → status = "approved"
8. Leader can then "Publish" event
```

#### Business Rules
- `[E10]` Events require **Admin approval** before publishing.
- `[E11]` Venue is requested by **type** (e.g., "Auditorium"); Admin assigns specific venue.
- `[E12]` MomentBucket is disabled by default.

---

### 3.2 Edit Event

| Item | Description |
|------|-------------|
| **Trigger** | Leader taps "Edit" on their event |
| **Editable Before Publish** | All fields |
| **Editable After Publish** | Description, Image only |

#### Business Rules
- `[E13]` Cannot change date/time after publishing (use Delay instead).
- `[E14]` Cannot change capacity below current registrations.

---

### 3.3 Publish Event

| Item | Description |
|------|-------------|
| **Trigger** | Leader taps "Publish" on approved event |
| **Flow** | Event visible in Discovery → Students can register |

---

### 3.4 Delay Event

| Item | Description |
|------|-------------|
| **Trigger** | Leader taps "Delay Event" |
| **UI Elements** | New date/time picker, Reason input |

#### Flow
```
1. Leader enters new date/time
2. Enters reason (required)
3. Request sent to Management for verification
4. Management approves/rejects delay
5. If approved → Event status → "delayed"
6. All registered students notified
7. Students can cancel without penalty
```

#### Business Rules
- `[E13]` Delay requires **Management verification** before taking effect.

---

### 3.5 Cancel Event

| Item | Description |
|------|-------------|
| **Trigger** | Leader taps "Cancel Event" |
| **UI Elements** | Reason input (required) |

#### Flow
```
1. Leader enters cancellation reason
2. Event status → "cancelled"
3. All registered students notified
4. Registrations marked as cancelled
```

#### Business Rules
- `[E15]` Cancellation reason is **required**.
- `[E16]` All registrants receive push notification.

---

### 3.6 Check-In Students (QR Scanner)

| Item | Description |
|------|-------------|
| **Trigger** | Leader opens Check-In Scanner during event |
| **UI Elements** | Camera scanner, Manual search fallback |

> **For Event Type**: `event` (regular events)

#### Flow
```
1. Leader opens scanner
2. Scans student's Digital ID QR
3. System looks up student → checks registration
   └─ If registered → mark "attended"
   └─ If not registered → "Student not registered" error
4. Success sound/vibration
5. Student name shown briefly
```

> **No student confirmation needed** - check-in is leader-side only (avoids network issues in crowds).

#### Manual Fallback
| Field | Purpose |
|-------|---------|
| Search by name | Find student if QR fails |
| Manual check-in | Tap to mark attended |

---

### 3.7 Mark Presence (Volunteer Events)

| Item | Description |
|------|-------------|
| **Trigger** | Leader/Committee opens Presence Marking during volunteer event |
| **UI Elements** | List of registered students with checkboxes |

> **For Event Type**: `volunteer`  
> **Who Can Mark**: Leaders AND Committee members

#### Flow
```
1. Leader/Committee opens Presence View
2. List shows all registered students
3. Tap checkbox to mark present
4. Status → "attended"
5. Changes saved automatically
```

#### Business Rules
- `[E17]` Volunteer events use **manual presence marking**, not QR.
- `[E18]` Committee members can mark presence (not just president).
- `[E19]` Marking can happen during or after the event.

---

### 3.8 View Registrations

| Item | Description |
|------|-------------|
| **Trigger** | Leader navigates to Event → Registrations |
| **UI Elements** | List with status filters |

#### Registration Statuses
| Status | Display |
|--------|---------|
| `registered` | ✅ Registered |
| `waitlisted` | ⏳ Waitlisted (#position) |
| `attended` | 🎉 Attended |
| `cancelled` | ❌ Cancelled |
| `no_show` | ⚠️ No Show |

---

### 3.9 Enable MomentBucket

| Item | Description |
|------|-------------|
| **Trigger** | Leader toggles MomentBucket during/after event |
| **Purpose** | Shared photo album for event attendees |

#### Flow
```
1. Leader enables MomentBucket
2. Attendees can upload photos
3. Photos visible to all attendees
4. Leader can moderate (delete inappropriate)
```

---

### 3.10 Complete Event

| Item | Description |
|------|-------------|
| **Trigger** | Automatic after event end time + buffer, or manual by leader |
| **Flow** | Status → "completed" → Badge awards processed |

#### Post-Event Actions
| Action | Who |
|--------|-----|
| Award attendance badges | System (automatic) |
| Mark no-shows | System (registered but not attended) |
| Close MomentBucket uploads | System (after X days) |

---

## 4. Summary of Business Rules

| ID | Rule |
|----|------|
| E1 | Time conflicts warn but don't block |
| E2 | Waitlist auto-promotes (FIFO) |
| E3 | Waitlist promotion triggers notification |
| E4 | Cannot cancel after event started |
| E5 | Cancellation auto-promotes waitlist |
| E6 | QR is student's Digital ID |
| E7 | Check-in available during event window |
| E8 | MomentBucket for attendees only |
| E9 | MomentBucket must be enabled |
| E10 | Events require Admin approval |
| E11 | Venue requested by type, assigned by Admin |
| E12 | MomentBucket disabled by default |
| E13 | Cannot change date/time after publish |
| E14 | Cannot reduce capacity below registrations |
| E15 | Cancel reason required |
| E16 | All registrants notified on cancel |
| E17 | Volunteer uses manual presence marking |
| E18 | Committee can mark presence |
| E19 | Presence marking during/after event |

---

## 5. Resolved Questions

| Question | Resolution |
|----------|------------|
| Badge Awards | Defer to Gamification spec |
| MomentBucket Moderation | Leaders can delete; attendees flag (nice-to-have) |
| Check-in Buffer | 30 min before, 30 min after event times |

---

## 6. Technical Notes

### Offline Check-in Mode (Nice-to-Have)

> **Problem**: Events may have poor connectivity (crowds, indoor venues).

| Feature | Description |
|---------|-------------|
| **Pre-download attendee list** | Before event, leader can download registered students + QR hashes |
| **Offline scanning** | App validates QR against local cache |
| **Sync on reconnect** | Check-ins sync to server when connection restored |

#### Implementation Consideration
- Store hashed QR values, not full student data (privacy)
- Show "Offline Mode" indicator in UI
- Conflict resolution: server wins if discrepancy

> **Complexity**: Medium-High. Implement as Phase 2 if time permits.

---

*Document updated based on user feedback.*
