# CLUBSO Class Diagram Implementation Plan

## Overview
This document defines the complete class structure for the CLUBSO system, organized by domain. The classes include attributes, methods (business logic), and relationships derived from:
- Finalized 28-table ERD
- Business rules from `conversation_summary_erd_to_class_diagram.md`
- User clarifications gathered through Q&A

> [!IMPORTANT]
> **Decision Made**: Volunteer opportunities are modeled as a type of Event (`eventType: volunteer`) rather than a separate class, since both share similar attributes and workflows (capacity, registration, check-in, badges).

---

## Domain Overview (7 Domains, 30+ Classes)

| Domain | Classes |
|--------|---------|
| **Core** | University, Profile, Student, SystemSettings |
| **Club** | Club, ClubMembership, ClubApplication, ClubDocument, LeadershipTransfer, ClubCategoryMapping |
| **Event** | Event, EventRegistration, Venue, VenueBooking, EventCategoryMapping |
| **Social** | Post, PostComment, MomentBucket, MomentPhoto |
| **Gamification** | Badge, EarnedBadge |
| **Admin** | Notification, NotificationRecipient, Report, ActivityLog, ClubHealthReport |
| **AI Assistant** | ChatSession, ChatMessage (Local Storage Only) |
| **Lookup** | ClubCategory, EventCategory, BadgeType, VenueType |

---

## 1. Core Domain

### 1.1 University
```
University
──────────────────────────
- id: UUID (PK)
- name: String
- abbreviatedName: String? (e.g., "TAR UMT")
- emailDomain: String? (e.g., "tarumt.edu.my")
- logoUrl: String?
- isActive: Boolean
- createdAt: DateTime
──────────────────────────
+ getActiveClubs(): List<Club>
+ getStudentCount(): Integer
```

### 1.2 Profile
```
Profile
──────────────────────────
- id: UUID (PK) [Supabase Auth UID]
- universityId: UUID (FK)
- email: String (unique)
- firstName: String
- lastName: String
- avatarUrl: String?
- isActive: Boolean
- isAdmin: Boolean [default: false]
- createdAt: DateTime
──────────────────────────
+ getFullName(): String
+ isAdmin(): Boolean
+ deactivate(): void
```

> [!NOTE]
> **Design Decision**: The database uses a simple `is_admin` boolean. Admin permission checks (what an admin CAN do) are handled at the **application/service layer** rather than as methods on the Profile class. This keeps the data model simple while allowing flexible permission logic in code.

### 1.3 Student
```
Student
──────────────────────────
- id: UUID (PK)
- profileId: UUID (FK, unique)
- faculty: String?
- programme: String?
- intakeYear: Integer?
- currentYear: Integer?
- currentSem: Integer?
- qrCode: String? (Digital ID QR data)
- createdAt: DateTime
──────────────────────────
+ generateDigitalId(): String
+ getClubMemberships(): List<ClubMembership>
+ getUpcomingEvents(): List<Event>
+ getEarnedBadges(): List<EarnedBadge>
+ getBadgeCount(badgeType: BadgeType): Integer
+ isLonewolf(): Boolean [no club memberships]
+ canRegisterForEvent(eventId: UUID): Boolean [conflict check]
+ canApplyToClub(clubId: UUID): Boolean [not already member/pending]
+ getTotalReportCount(): Integer
```

> [!NOTE]
> **studentIdString (e.g., "22WMR12345")**: This is managed by the university registration system and accessed via the linked Profile. The Student entity focuses on co-curricular participation data.

### 1.4 SystemSettings
```
SystemSettings
──────────────────────────
- id: UUID (PK)
- universityId: UUID (FK)
- isEmergency: Boolean [kill switch]
- emergencyMessage: String?
- emergencyActivatedAt: DateTime?
- emergencyActivatedBy: UUID? (FK to Profile)
- healthScoreThreshold: Integer [default: 30]
- lastHealthScoreCalculation: DateTime?
──────────────────────────
+ activateEmergency(adminId: UUID, message: String): void
+ deactivateEmergency(adminId: UUID): void
+ isEmergencyActive(): Boolean
+ cancelTodaysEvents(): void [triggered by emergency]
```

---

## 2. Club Domain

### 2.1 Club
```
Club
──────────────────────────
- id: UUID (PK)
- universityId: UUID (FK)
- clubCategoryId: UUID (FK)
- createdBy: UUID (FK to Profile)
- name: String
- description: String?
- clubImageUrl: String?
- clubBackgroundUrl: String?
- eventCount: Integer? [cached]
- memberCount: Integer? [cached]
- isClub: Boolean? [true=club, false=society]
- clubStatus: ClubStatus
- healthScore: Float? [0-100, calculated weekly]
- createdAt: DateTime
──────────────────────────
+ getPresident(): ClubMembership?
+ getCommittee(): List<ClubMembership>
+ getMembers(): List<ClubMembership>
+ getMemberCount(): Integer
+ getActiveMemberCount(): Integer [attended event in last 30 days]
+ getPublicPosts(): List<Post>
+ getPrivatePosts(): List<Post>
+ calculateHealthScore(): Float
+ suspend(adminId: UUID): void
+ activate(adminId: UUID): void
+ getPinnedAnnouncements(): List<Post>
```

> [!NOTE]
> **Categories (Many-to-Many)**: Clubs can have multiple categories via the `ClubCategoryMapping` junction table. Same for Events via `EventCategoryMapping`.

**Enum: ClubStatus**
```
ClubStatus
──────────────────────────
- pending
- active
- suspended
- dissolved
```

### 2.2 ClubMembership
```
ClubMembership
──────────────────────────
- id: UUID (PK)
- clubId: UUID (FK)
- studentId: UUID (FK)
- role: MembershipRole
- joinedAt: DateTime
- removedAt: DateTime?
- removedBy: UUID? (FK to Profile)
──────────────────────────
+ isLeader(): Boolean [president or committee]
+ isPresident(): Boolean
+ promote(newRole: MembershipRole, promotedBy: UUID): void
+ demote(newRole: MembershipRole, demotedBy: UUID): void
+ remove(removedBy: UUID): void
```

**Enum: MembershipRole** (Hardcoded - code logic depends on these)
```
MembershipRole
──────────────────────────
- member
- committee
- secretary
- treasurer
- vice_president
- president
```

### 2.3 ClubApplication
```
ClubApplication
──────────────────────────
- id: UUID (PK)
- clubId: UUID (FK)
- studentId: UUID (FK)
- reviewedBy: UUID? (FK to Profile)
- motivation: String? [why do you want to join?]
- contribution: String? [what can you contribute?]
- skillTags: SkillTag[]? [array of skill enums]
- portfolioUrl: String?
- commitmentLevel: Integer? [0-100 slider, percentage]
- prefDepartment: String? [preferred club department]
- declineReason: String? [reason if rejected by leader OR student]
- status: ApplicationStatus
- createdAt: DateTime
- updatedAt: DateTime?
──────────────────────────
+ approve(reviewerId: UUID): void [status -> approved_pending_student]
+ reject(reviewerId: UUID, reason: String): void
+ studentAccept(): ClubMembership [student accepts the approval]
+ studentReject(reason: String): void [student declines the acceptance]
+ isExpired(): Boolean [> 14 days pending]
+ needsUrgentReview(): Boolean [approaching 14 days]
```

**Enum: SkillTag** (Hardcoded skill options)
```
SkillTag
──────────────────────────
- leadership
- communication
- design
- photography
- videography
- writing
- social_media
- event_planning
- finance
- marketing
- technical
- sports
- music
- art
- public_speaking
```

**Enum: ApplicationStatus**
```
ApplicationStatus
──────────────────────────
- pending
- approved_pending_student [leader approved, awaiting student confirmation]
- accepted [student confirmed]
- rejected_by_leader
- rejected_by_student [student declined acceptance]
- expired
```

### 2.4 ClubDocument (Memory Vault)
```
ClubDocument
──────────────────────────
- id: UUID (PK)
- clubId: UUID (FK)
- documentType: DocumentType [enum]
- name: String
- fileUrl: String
- uploadedAt: DateTime
- uploadedBy: UUID (FK to Profile)
──────────────────────────
+ download(): FileStream
+ delete(deletedBy: UUID): void
```

**Enum: DocumentType**
```
DocumentType
──────────────────────────
- constitution
- minutes
- financial_report
- event_proposal
- other
```

**Enum: PostType**
```
PostType
──────────────────────────
- announcement
- update
- gallery
- poll
```

### 2.5 LeadershipTransfer
```
LeadershipTransfer
──────────────────────────
- id: UUID (PK)
- clubId: UUID (FK)
- currentPresidentId: UUID (FK to Student)
- newPresidentId: UUID (FK to Student)
- status: TransferStatus
- requestedAt: DateTime
- reviewedAt: DateTime?
- reviewedBy: UUID? (FK to Profile - Admin)
──────────────────────────
+ approve(adminId: UUID): void
  [demotes old president to member]
  [removes new president from ALL other clubs]
  [promotes new president]
+ reject(adminId: UUID): void
```

**Enum: TransferStatus**
```
TransferStatus
──────────────────────────
- pending
- approved
- rejected
```

---

## 3. Event Domain

### 3.1 Event
```
Event
──────────────────────────
- id: UUID (PK)
- clubId: UUID (FK)
- eventCategoryId: UUID (FK) [single category, same as clubs]
- venueId: UUID? (FK) [null for volunteer]
- createdById: UUID (FK to Profile)
- reviewedById: UUID? (FK to Profile - Admin)
- title: String
- description: String
- imageUrl: String?
- eventType: EventType
- startTime: DateTime
- endTime: DateTime
- capacity: Integer?
- minCapacity: Integer?
- registeredCount: Integer [default: 0]
- waitlistSize: Integer [default: 0]
- registrationDeadline: DateTime?
- status: EventStatus
- requiresCheckIn: Boolean [default: true]
- momentBucketEnabled: Boolean [default: false]
- createdAt: DateTime
──────────────────────────
+ publish(): void [submit for approval]
+ approve(adminId: UUID): void
+ reject(adminId: UUID): void
+ cancel(cancelledBy: UUID): void [notifies all registered]
+ delay(newStartTime: DateTime, newEndTime: DateTime): void [notifies all]
+ complete(): void
+ registerStudent(studentId: UUID): EventRegistration
+ unregisterStudent(studentId: UUID): void [auto-promote waitlist]
+ checkInStudent(studentId: UUID, qrData: String): void [for events]
+ markPresence(studentId: UUID): void [for volunteers - manual]
+ isAtCapacity(): Boolean
+ hasMinimumCapacity(): Boolean
+ getRegisteredStudents(): List<EventRegistration>
+ getWaitlist(): List<EventRegistration>
+ getAttendedStudents(): List<EventRegistration>
+ awardBadges(): void [batch after event ends]
+ enableMomentBucket(): MomentBucket
+ getConflictingEvents(studentId: UUID): List<Event>
```

**Enum: EventType**
```
EventType
──────────────────────────
- event [regular event, QR check-in]
- volunteer [manual presence marking]
```

**Enum: EventStatus** (Hardcoded - triggers logic)
```
EventStatus
──────────────────────────
- draft
- pending_approval
- approved
- published
- delayed
- cancelled
- completed
```

### 3.2 EventRegistration
```
EventRegistration
──────────────────────────
- id: UUID (PK)
- eventId: UUID (FK)
- studentId: UUID (FK)
- status: RegistrationStatus
- registeredAt: DateTime
- waitlistPosition: Integer? [null if not waitlisted]
- checkedInAt: DateTime?
- checkedInBy: UUID? (FK to Profile - leader who scanned)
──────────────────────────
+ checkIn(scannedByLeaderId: UUID): void [leader scans student QR]
+ cancel(): void [triggers promoteFromWaitlist]
+ promoteFromWaitlist(): void [auto-called when spot opens]
+ isAttended(): Boolean
+ isWaitlisted(): Boolean
```

**Enum: RegistrationStatus** (Hardcoded - triggers badge logic)
```
RegistrationStatus
──────────────────────────
- registered
- waitlisted
- attended
- cancelled
- no_show
```

### 3.3 Venue
```
Venue
──────────────────────────
- id: UUID (PK)
- universityId: UUID (FK)
- venueTypeId: UUID (FK)
- name: String
- capacity: Integer
- location: String?
- isActive: Boolean
──────────────────────────
+ getAvailableSlots(date: Date): List<TimeSlot>
+ isAvailable(startTime: DateTime, endTime: DateTime): Boolean
+ getBookings(date: Date): List<VenueBooking>
```

### 3.4 VenueBooking
```
VenueBooking
──────────────────────────
- id: UUID (PK)
- venueId: UUID (FK)
- eventId: UUID (FK)
- venueTypeRequested: UUID (FK to VenueType)
- requestedAt: DateTime
- status: BookingStatus
- approvedAt: DateTime?
- approvedBy: UUID? (FK to Profile - Admin)
- startTime: DateTime
- endTime: DateTime
──────────────────────────
+ approve(adminId: UUID, venueId: UUID): void [assigns specific venue]
+ reject(adminId: UUID): void
+ hasConflict(): Boolean [check time overlap]
```

**Enum: BookingStatus**
```
BookingStatus
──────────────────────────
- pending
- approved
- rejected
- cancelled
```

---

## 4. Social Domain

### 4.1 Post
```
Post
──────────────────────────
- id: UUID (PK)
- clubId: UUID? (FK) [null for university admin posts]
- profileId: UUID (FK to Profile) [author - allows management to post]
- postType: PostType [enum]
- caption: String
- imageUrl: String?
- isPublic: Boolean [true=public feed, false=members only]
- isPinned: Boolean [default: false]
- pinnedDays: Integer? [number of days to pin, null=not pinned]
- isUniversityPost: Boolean [default: false]
- createdAt: DateTime
──────────────────────────
+ pin(days: Integer): void [ONLY for non-public posts]
+ unpin(): void
+ delete(deletedBy: UUID): void [deletes all comments]
+ getComments(): List<PostComment>
+ isAnnouncement(): Boolean [isPinned == true]
+ canBeSeenBy(studentId: UUID): Boolean [visibility check]
+ canBePinned(): Boolean [only non-public posts can be pinned]
```

> [!NOTE]
> **Pin Restriction**: Public posts CANNOT be pinned (that would flood the main feed). Only non-public posts can be pinned inside the club's own feed.

### 4.2 PostComment
```
PostComment
──────────────────────────
- id: UUID (PK)
- postId: UUID (FK)
- studentId: UUID (FK)
- content: String
- isFlaggedByML: Boolean [default: false]
- moderationStatus: ModerationStatus
- isHidden: Boolean [default: false]
- reportCount: Integer [default: 0]
- createdAt: DateTime
──────────────────────────
+ flagAsHarmful(): void [ML on device]
+ hide(): void [auto-hide after X reports]
+ delete(deletedBy: UUID): void
+ canBePosted(): Boolean [ML didn't block]
```

**Enum: ModerationStatus**
```
ModerationStatus
──────────────────────────
- clean
- flagged_by_ml
- pending_review
- reviewed_acceptable
- reviewed_hidden
- reviewed_warning_issued
- user_suspended_from_commenting
```

### 4.3 MomentBucket
```
MomentBucket
──────────────────────────
- id: UUID (PK)
- eventId: UUID (FK)
- createdById: UUID (FK to Profile)
- isEnabled: Boolean [default: true]
- publicAccessEndsAt: DateTime [1 week after event ends]
- isArchived: Boolean [default: false]
- createdAt: DateTime
──────────────────────────
+ getPhotos(): List<MomentPhoto>
+ addPhoto(studentId: UUID, photoUrl: String, caption: String?): MomentPhoto
  [only checked-in students can add]
+ deletePhoto(photoId: UUID, deletedBy: UUID): void
+ archive(): void [moves to event history]
+ isPubliclyAccessible(): Boolean [within 1 week of event]
+ canUpload(studentId: UUID): Boolean [is checked-in + limit 2 photos per student]
```

### 4.4 MomentPhoto
```
MomentPhoto
──────────────────────────
- id: UUID (PK)
- momentBucketId: UUID (FK)
- uploadedById: UUID (FK to Student)
- photoUrl: String
- caption: String?
- uploadedAt: DateTime
──────────────────────────
+ delete(deletedBy: UUID): void [leader or uploader]
```

---

## 5. Gamification Domain

### 5.1 Badge (from BadgeType lookup)
```
Badge
──────────────────────────
- id: UUID (PK)
- badgeTypeId: UUID (FK)
- name: String
- description: String
- isStackable: Boolean [can accumulate count]
──────────────────────────
```

> [!NOTE]
> **iconUrl**: Badge icons are defined in the `BadgeType` lookup table, not on the Badge itself.

**Badge Types (Suggested)**
| Name | Description | Stackable |
|------|-------------|------|
| EventParticipant | Attended events | Yes |
| Volunteer | Completed volunteer work | Yes |
| EarlyBird | First 10 to register | No |
| ClubExplorer | Joined 3+ clubs | No |
| SocialButterfly | Attended events from 5+ clubs | No |

### 5.2 EarnedBadge
```
EarnedBadge
──────────────────────────
- id: UUID (PK)
- studentId: UUID (FK)
- badgeId: UUID (FK)
- count: Integer [for count-based badges]
- earnedAt: DateTime
- sourceType: BadgeSourceType [what triggered the badge]
- sourceId: UUID? [event ID, club ID, or null for system]
──────────────────────────
+ incrementCount(): void
```

**Enum: BadgeSourceType**
```
BadgeSourceType
──────────────────────────
- event [attendance/participation]
- committee [active committee member badge]
- club [club-related achievement]
- system [auto-awarded by system, e.g., joining X clubs]
```

---

## 6. Admin Domain

### 6.1 Notification
```
Notification
──────────────────────────
- id: UUID (PK)
- type: NotificationType
- title: String
- body: String
- data: JSON? [additional context]
- createdAt: DateTime
──────────────────────────
+ send(recipientIds: List<UUID>): void
```

**Enum: NotificationType** (Hardcoded - distinct UI templates)
```
NotificationType
──────────────────────────
- application_approved
- application_rejected
- event_cancelled
- event_delayed
- event_reminder [2 hours before]
- waitlist_promotion
- badge_earned
- announcement_posted
- emergency_alert
```

### 6.2 NotificationRecipient
```
NotificationRecipient
──────────────────────────
- id: UUID (PK)
- notificationId: UUID (FK)
- profileId: UUID (FK)
- isRead: Boolean [default: false]
- readAt: DateTime?
- sentAt: DateTime
──────────────────────────
+ markAsRead(): void
```

### 6.3 Report
```
Report
──────────────────────────
- id: UUID (PK)
- reporterId: UUID (FK to Profile)
- contentType: ContentType [what is being reported]
- targetId: UUID [post, comment, event, or club ID]
- reason: String
- status: ReportStatus
- reviewedAt: DateTime?
- reviewedBy: UUID? (FK to Profile) [leader or admin]
- actionTaken: ReportAction?
- createdAt: DateTime
──────────────────────────
+ review(reviewerId: UUID, action: ReportAction): void
+ dismiss(reviewerId: UUID): void
```

**Enum: ContentType** (Replaces ReportTargetType)
```
ContentType
──────────────────────────
- post
- comment
- event
- club
```

**Enum: ReportStatus**
```
ReportStatus
──────────────────────────
- pending
- reviewed
- dismissed
```

**Enum: ReportAction**
```
ReportAction
──────────────────────────
- content_hidden
- content_deleted
- warning_issued
- user_suspended_from_commenting
- acceptable [no action needed]
- mishandled [flagged incorrectly]
```

### 6.4 ActivityLog
```
ActivityLog
──────────────────────────
- id: UUID (PK)
- actorType: ActorType
- actorId: UUID
- action: ActionType
- targetType: String
- targetId: UUID
- metadata: JSON
- createdAt: DateTime
──────────────────────────
+ getActivityFor(targetId: UUID): List<ActivityLog>
```

**Enum: ActorType** (Hardcoded - audit filtering)
```
ActorType
──────────────────────────
- student
- leader
- admin
- system
```

**Enum: ActionType** (Hardcoded - audit filtering)
```
ActionType
──────────────────────────
- created
- updated
- deleted
- approved
- rejected
- suspended
- activated
- checked_in
- badge_awarded
- emergency_activated
- emergency_deactivated
- report_reviewed
```

---

### 6.5 ClubHealthReport
```
ClubHealthReport
──────────────────────────
- id: UUID (PK)
- clubId: UUID (FK)
- calculatedAt: DateTime [end of month snapshot]
- eventCountMonth: Integer [events in past month]
- activeMemberCount: Integer [attended event in past month]
- totalMemberCount: Integer
- postCountMonth: Integer [posts in past month]
- healthScore: Integer [0-100, weighted algorithm]
- status: HealthStatus
- previousScore: Integer? [for trend comparison]
──────────────────────────
+ calculateScore(): Integer [weighted: events 40%, active members 40%, posts 20%]
+ isAtRisk(): Boolean [score < threshold]
+ isGhostClub(): Boolean [score < 20]
+ getTrend(): Trend [improving, stable, declining]
```

> [!NOTE]
> **Calculation Schedule**: Health scores are calculated at the **end of each month** and management is notified of clubs with declining or at-risk scores.

**Enum: HealthStatus**
```
HealthStatus
──────────────────────────
- healthy [score >= 70]
- at_risk [score 30-69]
- ghost [score < 30]
```

### 6.6 ReportGenerator (Service Class)
```
ReportGenerator
──────────────────────────
[Static/Service class for generating exports]
──────────────────────────
+ generateClubActivityReport(clubId: UUID, dateRange: DateRange): PDF
+ generateUniversityReport(universityId: UUID, semester: String): PDF
+ generateStudentParticipationReport(studentId: UUID): PDF
+ generateHealthScoreReport(universityId: UUID): PDF
+ exportToCsv(data: List<Any>, columns: List<String>): CSV
+ getParticipationSummary(studentId: UUID): ParticipationSummary
```

**Helper: ParticipationSummary** (Computed View)
```
ParticipationSummary
──────────────────────────
- studentId: UUID
- clubsJoined: Integer
- eventsAttended: Integer
- volunteerHours: Integer
- badgesEarned: Integer
- topBadge: Badge?
- activeClubs: List<Club>
──────────────────────────
+ toJSON(): JSON
+ toPDF(): PDF
```

> [!NOTE]
> **ParticipationSummary Purpose**: This is a computed view (not stored in DB) used for the **"Participation Record"** feature from proposals. It aggregates a student's co-curricular portfolio for: (1) Exporting to PDF for job applications, (2) Admin reports on student engagement, (3) Student profile display. This is NOT a table, just a data structure generated on-demand.

---

## 7. AI Assistant Domain

### 7.1 ChatSession
```
ChatSession [LOCAL STORAGE ONLY]
──────────────────────────
- id: UUID (local)
- studentId: UUID (reference only)
- createdAt: DateTime [today only, deleted at midnight]
- messages: List<ChatMessage> [local]
- context: JSON? [cached student context for LLM]
──────────────────────────
+ sendMessage(content: String): ChatMessage
+ getMessages(): List<ChatMessage>
+ refreshContext(): void [fetch latest student data for LLM]
+ getRecommendedClubs(): List<Club>
+ getRecommendedEvents(): List<Event>
+ clearSession(): void [auto-called at midnight]
```

> [!IMPORTANT]
> **No Server Storage**: Chat sessions are stored **locally on the device only** and are **deleted at the end of the day**. There is NO conversation history on the server. This design prioritizes privacy and reduces storage costs.

### 7.2 ChatMessage
```
ChatMessage
──────────────────────────
- id: UUID (PK)
- sessionId: UUID (FK)
- role: MessageRole [user or assistant]
- content: String
- metadata: JSON? [action taken, clubs mentioned, etc.]
- createdAt: DateTime
──────────────────────────
+ containsAction(): Boolean [check if response has actionable items]
+ getReferencedClubs(): List<Club>
+ getReferencedEvents(): List<Event>
```

**Enum: MessageRole**
```
MessageRole
──────────────────────────
- user
- assistant
```

**LLM Context (What the AI Knows)**
```
StudentContext
──────────────────────────
- studentId: UUID
- faculty: String
- joinedClubs: List<ClubSummary>
- attendedEvents: List<EventSummary>
- earnedBadges: List<BadgeSummary>
- upcomingEvents: List<EventSummary>
- interests: List<String>? [inferred or explicit]
──────────────────────────
[Used to provide context to LLM for personalized recommendations]
```

---

## 8. Lookup Tables (Admin Managed)

These are simple ID/Name tables for dynamic categories (admin-managed):

```
ClubCategory { id, name, description?, iconUrl? }
EventCategory { id, name, description?, iconUrl? }
BadgeType { id, name, description, iconUrl }
VenueType { id, name, description? }
```

### Junction Tables (Many-to-Many)
```
ClubCategoryMapping { clubId (FK), categoryId (FK) }
EventCategoryMapping { eventId (FK), categoryId (FK) }
```

---

## Key Relationships Summary

```
University 1──* Profile
University 1──* Club
University 1──* Venue
University 1──1 SystemSettings

Profile 1──0..1 Student [profile can be admin without student record]
Profile 1──* ActivityLog [as actor]

Student 1──* ClubMembership
Student 1──* ClubApplication
Student 1──* EventRegistration
Student 1──* EarnedBadge
Student 1──* PostComment
Student 1──* Report [as reporter]
Student 1──* MomentPhoto
Student 1──* ChatSession

Club 1──* ClubMembership
Club 1──* ClubApplication
Club 1──* ClubDocument
Club 1──* Event
Club 1──* Post
Club 1──* ClubHealthReport [monthly snapshots]
Club *──* ClubCategory [via ClubCategoryMapping]

Event 1──* EventRegistration
Event 1──0..1 MomentBucket
Event *──1 Venue [when approved]
Event *──* EventCategory [via EventCategoryMapping]

Post 1──* PostComment

ChatSession 1──* ChatMessage

Notification 1──* NotificationRecipient
NotificationRecipient *──1 Profile
```

---

## Verification Plan

Since this is a documentation deliverable (class diagram specification), verification will be:

### Manual Review
1. **Cross-reference with ERD**: Ensure all 28 tables from databases are represented
2. **Business rule check**: Verify methods align with documented business rules
3. **Enum validation**: Confirm all enums match those in `supabase_setup_instructions.md`

### User Validation
- The user will create the visual diagram by hand using this specification
- User confirms completeness and accuracy of the specification

---

## Files to Deliver

| File | Description |
|------|-------------|
| `class_specifications.md` | This document - complete class diagram specification |

