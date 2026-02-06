# Social Module Specification

> **Module**: Social Domain  
> **Status**: Draft v1.0  
> **Last Updated**: 2026-02-05

---

## 1. Overview

The Social module enables community interaction through posts, comments, and event photo sharing (MomentBucket).

### Entities Involved
| Entity | Role |
|--------|------|
| **Post** | Club/University announcements, updates, galleries, polls |
| **PostComment** | Student comments on posts |
| **MomentBucket** | Shared photo album for events |
| **MomentPhoto** | Individual photos in a bucket |
| **Report** | Content flagging by students |

---

## 2. Student Functionalities

### 2.1 View Main Feed (Home Tab)

| Item | Description |
|------|-------------|
| **Default Screen** | Home tab is the **app default** on launch |
| **Content** | Public posts from ALL clubs + **University announcements** |
| **UI Elements** | Post card: image/poll, caption, source name, timestamp, like count, comment count |

#### Feed Filter Tabs
| Tab | Shows |
|-----|-------|
| **All** | All public posts + university posts + private posts from joined clubs |
| **[Club 1 Name]** | Posts from Club 1 only |
| **[Club 2 Name]** | Posts from Club 2 only |
| **[Club 3 Name]** | Posts from Club 3 only |

> **Note**: Filter tabs show user's joined clubs (max 3). Non-members only see "All" tab.

#### Feed Visibility Rules
| User Status | What They See |
|-------------|---------------|
| Any student | All **public** posts from all clubs + university posts |
| Club member | Public posts + **private** posts from joined clubs |

#### University Posts
| Feature | Description |
|---------|-------------|
| Source | University management |
| Types | Announcements, **Polls**, Updates |
| Visibility | All students in university |

---

### 2.2 View Club Detail Page

| Item | Description |
|------|-------------|
| **Trigger** | User taps on a club card |
| **Layout** | Two tabs: **Details** and **Posts** |

#### Tab: Details
- Club description, member count, event count
- Join/Leave button
- Upcoming events preview

#### Tab: Posts (Club Feed)
| User Status | What They See |
|-------------|---------------|
| Non-member | Only **public** posts from that club |
| Member | Both public AND **private** posts |

---

### 2.3 View Post Detail

| Item | Description |
|------|-------------|
| **Trigger** | User taps on a post |
| **UI Elements** | Full image, caption, comments section, like count |

---

### 2.4 Comment on Post

| Item | Description |
|------|-------------|
| **Trigger** | User taps comment input on post |
| **Flow** | Type comment → Submit → ML moderation check |

#### Comment Visibility Rules
| Post Type | Who Can Comment |
|-----------|------------------|
| **Public** post | Any student (public comments) |
| **Private** post | Members only |

#### Moderation Flow
```
1. Student submits comment
2. TFLite model scans for inappropriate content
3. If CLEAN → Comment visible immediately
4. If FLAGGED → Comment auto-hidden, marked for review
5. Leader/Admin reviews flagged comments
```

#### Success Conditions
- For private posts: user is member of the club
- Comment not empty
- User not suspended from commenting

#### Failure Conditions
| Condition | Message |
|-----------|---------||
| Not a member (private post) | "Join this club to comment on this post" |
| Suspended | "You are temporarily suspended from commenting" |
| Empty comment | "Comment cannot be empty" |

---

### 2.5 Report Content

| Item | Description |
|------|-------------|
| **Trigger (Post)** | User taps "..." menu → Report |
| **Trigger (Comment)** | User swipes left on comment → Report |
| **UI Elements** | Bottom sheet with reason options |

#### Report Reasons
- Inappropriate content
- Spam
- Harassment
- Misinformation
- Other (text input)

#### Flow
```
1. User selects reason
2. Optional: add details
3. Submit report
4. System creates Report record
5. Leader/Admin notified
```

---

### 2.6 View MomentBucket (Event Photos)

| Item | Description |
|------|-------------|
| **Trigger** | User taps "Moments" on Event Detail |
| **Visibility** | Only if `momentBucketEnabled == true` |
| **UI Elements** | Photo grid, upload button |

#### Access Rules
| User Type | Can View | Can Upload |
|-----------|----------|------------|
| Checked-in attendee | ✅ Yes | ✅ Yes |
| Registered but not checked-in | ❌ No | ❌ No |
| Non-registered student | ❌ No | ❌ No |
| After public access ends | ✅ Yes (if attended) | ❌ No |

---

### 2.7 Upload Photo to MomentBucket

| Item | Description |
|------|-------------|
| **Trigger** | User taps "+" in MomentBucket |
| **Source Options** | Camera (take new photo) OR Gallery (select existing) |
| **Limit** | 2 photos per student per event |

#### Success Conditions
- User checked into event
- Under photo limit
- Public access window still open

#### Failure Conditions
| Condition | Message |
|-----------|---------||
| Not checked in | "You must check in to upload photos" |
| Limit reached | "You've reached the 2 photo limit" |
| Window closed | "Photo uploads have closed for this event" |

---

### 2.8 Delete Own Photo from MomentBucket

| Item | Description |
|------|-------------|
| **Trigger** | User long-presses own photo → Delete |
| **Confirmation** | "Delete this photo?" dialog |
| **Effect** | Photo removed, count decremented |

---

## 3. Leader Functionalities

### 3.1 Create Post

| Item | Description |
|------|-------------|
| **Trigger** | Leader taps "+" on Club Feed |
| **UI Elements** | Type selector, image upload, caption, visibility toggle |

#### Post Types
| Type | Description |
|------|-------------|
| **announcement** | Important club news |
| **update** | General updates |
| **gallery** | Photo collection |
| **poll** | Interactive voting (future) |

#### Visibility Options
| Option | Who Can See |
|--------|-------------|
| Public | All students in university |
| Members Only | Club members only |

#### Pinning
| Rule | Description |
|------|-------------|
| Eligibility | Members-only posts ONLY |
| Duration | Leader selects days (max 7) |
| Limit | 1 pinned post per club |

---

### 3.2 Review Flagged Comments

| Item | Description |
|------|-------------|
| **Trigger** | Leader opens Moderation panel |
| **UI Elements** | List of flagged comments with actions |

#### Actions Available
| Action | Result |
|--------|--------|
| Approve | Comment becomes visible |
| Hide | Comment stays hidden |
| Warn | Comment hidden + warning to user |
| Suspend | User cannot comment for X days |

---

### 3.3 Manage MomentBucket

| Item | Description |
|------|-------------|
| **Trigger** | Leader opens Event settings |
| **Options** | Enable/disable bucket, extend access window |

---

### 3.4 Handle Reports

| Item | Description |
|------|-------------|
| **Trigger** | Leader views incoming reports |
| **Actions** | Hide content, Warn user, Escalate to admin |

---

## 4. Business Rules Summary

| ID | Rule |
|----|------|
| S1 | Public posts **cannot** be pinned |
| S2 | Only **1 pinned post** per club at a time |
| S3 | Pinned posts auto-unpin after selected duration |
| S4 | Comments scanned by TFLite before display |
| S5 | Flagged comments auto-hidden pending review |
| S6 | MomentBucket requires checked-in status |
| S7 | **2 photo limit** per student per event |
| S8 | Students can **delete own photos** from MomentBucket |
| S9 | Public access to MomentBucket ends **1 week** after event |
| S10 | Post caption max **255 characters** |
| S11 | Reported content reviewed within 48 hours (SLA) |
| S12 | Users suspended from commenting after 3 violations |

---

## 5. Moderation Status Enum

```
enum ModerationStatus {
  clean,                        // Passed ML check
  flagged_by_ml,               // Auto-flagged, pending review
  pending_review,              // Manually flagged for review
  reviewed_acceptable,         // Reviewed and approved
  reviewed_hidden,             // Reviewed and hidden
  reviewed_warning_issued,     // Hidden + warning sent
  user_suspended_from_commenting // User banned from commenting
}
```

---

## 6. Report Status Enum

```
enum ReportStatus {
  pending,        // Awaiting review
  investigating,  // Under review
  resolved,       // Action taken
  dismissed       // No action needed
}
```

---

## 7. Resolved Questions

| Question | Resolution |
|----------|------------|
| Who can see public posts? | All students at same university |
| Can non-members comment on public posts? | ✅ Yes - public posts allow public comments |
| Can non-members comment on private posts? | ❌ No - must be member |
| Photo moderation? | Manual review by leader (no ML for images in MVP) |
| Delete own comment? | Yes - within 5 minutes of posting |
| Delete own MomentBucket photo? | ✅ Yes |
| Like/reaction system? | ❌ Deferred (if have time) |
| Max caption length? | 255 characters |
| Polls in MVP? | ❌ Deferred (if have time) |

---

*Updated per user feedback - 2026-02-05*
