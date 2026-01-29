# Club Management Specification

> **Module**: Club Domain  
> **Status**: Draft for Review  
> **Last Updated**: 2026-01-28

---

## 1. Overview

Club Management covers how students discover, join, and interact with clubs, as well as how club leaders manage their organizations.

### Entities Involved
| Entity | Purpose |
|--------|---------|
| **Club** | Organization with members, events, posts |
| **ClubMembership** | Student's role within a club |
| **ClubApplication** | Request to join a club |
| **ClubDocument** | Stored files (constitution, reports) |
| **LeadershipTransfer** | President succession workflow |

### Roles
| Role | Description |
|------|-------------|
| `member` | Regular club member |
| `committee` | Has some management access |
| `secretary` | Administrative duties |
| `treasurer` | Financial duties |
| `vice_president` | Second in command |
| `president` | Full control (2FA required) |

---

## 2. Student Functionalities

### 2.1 Discover Clubs & Events

| Item | Description |
|------|-------------|
| **Trigger** | User navigates to Discovery tab |
| **UI Elements** | Search bar, Category filters, **Tab toggle (Clubs / Events)**, Club/Event cards |
| **Flow** | 1. Screen loads → 2. Fetch clubs AND events from user's university → 3. Display in tabbed view |

> **Design Decision**: Discovery combines **both Clubs and Events** in one tab to avoid user navigation back-and-forth.

#### AI Chatbot Integration
| Action | Behavior |
|--------|----------|
| **Pull down to refresh** | Reveals AI chatbot interface |
| **Chatbot purpose** | Help user find clubs based on interests |

#### Filtering Options
| Filter | Description |
|--------|-------------|
| Category | Academic, Sports, Cultural, etc. |
| Search | By club/event name |
| Status | Only `active` clubs shown (not pending/suspended) |

#### Success Conditions
- User is authenticated.
- User has a university linked.

#### Failure Conditions
| Condition | Message |
|-----------|---------||
| No results found | "No clubs or events match your search." |
| Network error | Pull-to-refresh reveals AI chatbot for assistance |

---

### 2.2 View Club Details

| Item | Description |
|------|-------------|
| **Trigger** | User taps on a club card |
| **UI Elements** | Club banner, Description, Member count, Event count, **Upcoming Events**, Posts (public), "Apply" button |

#### Visible Information
| Section | Visibility |
|---------|------------|
| Club info (name, description, image) | Public |
| Member count | Public |
| Upcoming events by this club | Public |
| Public posts | Public |
| Members-only posts | **Members only** |
| Full member list | **Leaders only** |

#### Business Rules
- `[C1]` Students who are already members see "View Membership" instead of "Apply".
- `[C2]` Students with pending applications see "Application Pending".

---

### 2.3 Apply to Club

| Item | Description |
|------|-------------|
| **Trigger** | User taps "Apply" button on club details |
| **UI Elements** | Application form modal/sheet |

#### Application Form Fields
| Field | Required | Pre-filled From Profile |
|-------|----------|------------------------|
| Motivation | ✅ Yes | No |
| Contribution | ✅ Yes | No |
| Skill Tags | ❌ No | ✅ Yes |
| Portfolio URL | ❌ No | ✅ Yes |
| Commitment Level (0-100%) | ❌ No | No |
| Preferred Department | ❌ No | No |

#### Flow
```
1. User taps "Apply"
2. System checks eligibility (see conditions)
3. Form displays with pre-filled data
4. User fills required fields
5. User taps "Submit"
6. Application created with status = "pending"
7. Notification sent to club leaders
8. Success message shown
```

#### Success Conditions
- User is not already a member of this club.
- User has no pending application to this club.
- **User has fewer than 3 club memberships.**

#### Failure Conditions
| Condition | Message |
|-----------|---------|
| Already a member | "You are already a member of this club." |
| Pending application exists | "You already have a pending application." |
| Club limit reached (3 clubs) | "You have reached the maximum of 3 club memberships." |
| Club is suspended | "This club is not accepting applications." |

#### Business Rules
- `[C3]` Students can be members of **maximum 3 clubs** simultaneously.
- `[C4]` Applications expire after **14 days** if not reviewed.
- `[C5]` Skill tags and portfolio URL auto-populate from student profile.

---

### 2.4 View My Applications

| Item | Description |
|------|-------------|
| **Trigger** | User navigates to Profile → My Applications |
| **UI Elements** | List of applications with status badges |

#### Application Statuses
| Status | Display | Action Available |
|--------|---------|-----------------|
| `pending` | ⏳ Pending | Cancel |
| `approved_pending_student` | ✅ Approved - Accept? | Accept / Decline |
| `accepted` | 🎉 Accepted | None |
| `rejected_by_leader` | ❌ Rejected | View Reason |
| `rejected_by_student` | ❌ Declined | None |
| `expired` | ⌛ Expired | Re-apply |

---

### 2.5 Respond to Approval

| Item | Description |
|------|-------------|
| **Trigger** | User views an `approved_pending_student` application |
| **UI Elements** | Accept button, Decline button, Decline reason input |

#### Accept Flow
```
1. User taps "Accept"
2. Confirmation dialog appears
3. User confirms
4. ClubMembership created with role = "member"
5. Application status → "accepted"
6. Notification sent to club leaders
7. Redirect to club page
```

#### Decline Flow
```
1. User taps "Decline"
2. Optional reason input appears
3. User enters reason (or skips)
4. Application status → "rejected_by_student"
5. Notification sent to club leaders
```

#### Business Rules
- `[C6]` Approvals expire after **7 days** if student doesn't respond.
- `[C7]` Declining does not prevent future applications.

---

### 2.6 Leave Club

| Item | Description |
|------|-------------|
| **Trigger** | User taps "Leave Club" on membership page |
| **UI Elements** | Confirmation dialog |

#### Flow
```
1. User taps "Leave Club"
2. Confirmation: "Are you sure you want to leave [Club Name]?"
3. User confirms
4. ClubMembership.removedAt = now()
5. Member removed from club
6. Success message
```

#### Failure Conditions
| Condition | Message |
|-----------|---------|
| User is President | "You must transfer leadership before leaving the club." |

#### Business Rules
- `[C8]` Presidents **cannot leave** without transferring leadership first.
- `[C9]` Leaving removes access to members-only posts immediately.

---

### 2.7 View My Clubs

| Item | Description |
|------|-------------|
| **Trigger** | User navigates to Profile → My Clubs |
| **UI Elements** | List of clubs with role badges |

---

## 3. Leader Functionalities

> **Who is a Leader?** Any member with role: `committee`, `secretary`, `treasurer`, `vice_president`, `president`

### 3.1 View Applications (Review Queue)

| Item | Description |
|------|-------------|
| **Trigger** | Leader navigates to Club Management → Applications |
| **UI Elements** | List of pending applications, sorted by date |

#### Displayed Information
| Field | Shown |
|-------|-------|
| Student name & avatar | ✅ |
| Motivation & Contribution | ✅ |
| Skill tags | ✅ |
| Portfolio URL (if provided) | ✅ |
| Commitment level | ✅ |
| Days pending | ✅ |

---

### 3.2 Approve/Reject Application

| Item | Description |
|------|-------------|
| **Trigger** | Leader taps on an application → Reviews → Taps Approve/Reject |

#### Approve Flow
```
1. Leader taps "Approve"
2. Confirmation dialog
3. Application status → "approved_pending_student"
4. Notification sent to student
5. Student has 7 days to accept/decline
```

#### Reject Flow
```
1. Leader taps "Reject"
2. Reason input appears (required)
3. Leader enters reason
4. Application status → "rejected_by_leader"
5. Notification sent to student with reason
```

#### Business Rules
- `[C10]` Rejection reason is **required** (accountability).
- `[C11]` Only leaders can approve/reject.
- `[C12]` President approval is logged in activity log.

---

### 3.3 View Members

| Item | Description |
|------|-------------|
| **Trigger** | Leader navigates to Club Management → Members |
| **UI Elements** | List of all members with roles, search, filters |

#### Actions Available
| Action | Who Can Perform |
|--------|-----------------|
| View profile | All leaders |
| Promote | President only |
| Demote | President only |
| Remove | President / Vice President |

---

### 3.4 Promote/Demote Member

| Item | Description |
|------|-------------|
| **Trigger** | President taps on member → Change Role |
| **UI Elements** | Role dropdown |

#### Role Hierarchy
```
president > vice_president > treasurer = secretary > committee > member
```

#### Business Rules
- `[C13]` Only the **President** can promote/demote.
- `[C14]` There can only be **ONE president** at a time.
- `[C15]` Promoting to President triggers **Leadership Transfer** (requires admin approval).

---

### 3.5 Remove Member

| Item | Description |
|------|-------------|
| **Trigger** | Leader taps "Remove" on member |
| **UI Elements** | Confirmation dialog, Reason input |

#### Flow
```
1. Leader taps "Remove Member"
2. Confirmation with reason input
3. ClubMembership.removedAt = now()
4. ClubMembership.removedBy = leader ID
5. Member removed
6. Notification sent to removed member
```

#### Business Rules
- `[C16]` Cannot remove the President.
- `[C17]` Removal reason is logged.

---

### 3.6 Transfer Leadership

| Item | Description |
|------|-------------|
| **Trigger** | President taps "Transfer Leadership" |
| **UI Elements** | Member selector, Confirmation |

#### Flow
```
1. President selects new president from members
2. Confirmation: "Request admin approval to transfer?"
3. LeadershipTransfer record created (status: pending)
4. Notification sent to Admins
5. Admin reviews and approves/rejects
6. If approved:
   - Old president → demoted to member
   - New president → promoted
   - New president → removed from ALL other clubs
   - 2FA enabled for new president
```

#### Business Rules
- `[C18]` Leadership transfer requires **Admin approval**.
- `[C19]` New president is **removed from all other club memberships**.
- `[C20]` New president **must enable 2FA** after transfer.

---

### 3.7 Manage Club Documents

| Item | Description |
|------|-------------|
| **Trigger** | Leader navigates to Club Management → Documents |
| **UI Elements** | File list, Upload button, Download, Delete |

#### Document Types
| Type | Description |
|------|-------------|
| `constitution` | Club rules |
| `minutes` | Meeting minutes |
| `financial_report` | Budget/spending |
| `event_proposal` | Event plans |
| `other` | Miscellaneous |

---

## 4. Summary of Business Rules

| ID | Rule |
|----|------|
| C1 | Members see "View Membership" instead of "Apply" |
| C2 | Pending applicants see "Application Pending" |
| C3 | Maximum 3 club memberships per student |
| C4 | Applications expire after 14 days |
| C5 | Skill tags pre-populate from profile |
| C6 | Approvals expire after 7 days |
| C7 | Declining doesn't prevent future applications |
| C8 | Presidents cannot leave without transferring |
| C9 | Leaving removes members-only access immediately |
| C10 | Rejection reason required |
| C11 | Only leaders can approve/reject |
| C12 | President actions logged |
| C13 | Only President can promote/demote |
| C14 | Only ONE president at a time |
| C15 | Promoting to President triggers transfer flow |
| C16 | Cannot remove President |
| C17 | Removal reason logged |
| C18 | Leadership transfer needs Admin approval |
| C19 | New president removed from other clubs |
| C20 | New president must enable 2FA |

---

## 5. Resolved Questions

| Question | Resolution |
|----------|------------|
| Club Creation | **Admin Exclusive** - students consult admins offline |
| Committee Permissions | Can **flag and take down destructive comments** |
| Waitlist | **No waitlist** - first come first served |

---

## 6. Notes for Event Management Spec

> The following items will be covered in **Event Management Specification**:
> - Event creation by leaders
> - Event check-in/presence marking (Committee can mark presence)
> - Post management by leaders

---

*Document updated based on user feedback.*

