# CLUBSO Project Context Summary

> **Last Updated**: 2025-12-28  
> **Purpose**: This document summarizes all decisions, documentation, and design work completed for the CLUBSO Final Year Project (FYP) to provide context for future conversations.

---

## Project Overview

**CLUBSO** is a University Co-curricular Club Management System designed as a mobile application for students and club leaders to manage club activities, events, and participation.

### Technology Stack
| Component | Technology |
|-----------|------------|
| Mobile App | Flutter (Dart) |
| Backend | Supabase (PostgreSQL, Auth, Storage, Edge Functions) |
| On-device ML | TFLite (content moderation) |
| AI Assistant | External LLM API |
| State Management | Riverpod |

---

## Actors / User Roles

| Role | Description |
|------|-------------|
| **Student** | Regular user - joins clubs, attends events, views participation |
| **Club Leader** | Student with leadership role - manages club, creates events, checks-in students |
| **Admin** | University staff - approves events/venues, monitors clubs (NOT part of mobile app, handled by teammate) |

**Note**: Club Leader **inherits** all Student capabilities.

---

## System Modules (12 Total)

| # | Module | Actor | Key Functions |
|---|--------|-------|---------------|
| 1 | Authentication | All | Register, Login, Edit Profile, Change Password, Logout |
| 2 | Club Management | Student | Browse, Search, View Details, Apply, Leave, View Status |
| 3 | Membership | Leader | View Members, Approve/Reject Applications, Promote, Demote, Remove |
| 4 | Event | Student | Browse, Search, Register, Cancel, Join Waitlist, View Digital ID |
| 5 | Event Management | Leader | Create Event, Edit, Cancel, Submit for Approval, Request Venue |
| 6 | Check-in | Student, Leader | Generate QR, View Digital ID, Scan QR, Mark Attendance |
| 7 | Social | Student, Leader | Create Post, Pin Announcement, Comment, Report, Upload Photos |
| 8 | Gamification | Student | View Badges, View Participation Summary, Export PDF |
| 9 | Notification | All | Push Notifications, Reminders, Status Updates |
| 10 | Analytics | Leader | View Club Stats, Health Score, Generate Reports |
| 11 | AI Assistant | Student | Chat, Get Recommendations |
| 12 | Admin | Admin | (Handled by teammate - not in mobile app scope) |

---

## Database Schema

### Table Count by Domain (28-30 Tables)

| Domain | Tables | Key Entities |
|--------|--------|--------------|
| Core | 4 | University, Profile, Student, SystemSettings |
| Club | 6 | Club, ClubMembership, ClubApplication, ClubDocument, LeadershipTransfer, ClubCategoryMapping |
| Event | 5 | Event, EventRegistration, Venue, VenueBooking, EventCategoryMapping |
| Social | 4 | Post, PostComment, MomentBucket, MomentPhoto |
| Gamification | 2 | Badge, EarnedBadge |
| Admin | 5 | Notification, NotificationRecipient, Report, ActivityLog, ClubHealthReport |
| Lookup | 4 | ClubCategory, EventCategory, BadgeType, VenueType |

### Key Design Decisions

1. **Multi-tenancy**: University is the root entity, all data filtered by university_id
2. **Profile vs Student**: Separated - Profile for auth, Student for academic data
3. **Many-to-Many Categories**: Junction tables (ClubCategoryMapping, EventCategoryMapping) for clubs/events with multiple categories
4. **Enums over Lookup Tables**: DocumentType and PostType converted to enums for simplicity
5. **Post visibility**: `isPublic: Boolean` instead of PostVisibility enum
6. **Post pinning**: `pinnedDays: Integer?` instead of pinnedUntil DateTime
7. **Badge stacking**: `isStackable: Boolean` to allow accumulating count
8. **Report types**: `ContentType` enum includes post, comment, event, club

### Enumerations (21 Total)

- **Status**: ClubStatus, EventStatus, ApplicationStatus, RegistrationStatus, BookingStatus, TransferStatus, ReportStatus, HealthStatus, ModerationStatus
- **Type**: EventType, ContentType, DocumentType, PostType, BadgeSourceType, NotificationType, ActionType, ActorType
- **Other**: MembershipRole, SkillTag, MessageRole

---

## Documentation Files Created

| File | Location | Description |
|------|----------|-------------|
| `class_specifications.md` | `materials/documentation/` | **PRIMARY** - Complete class diagram with all classes, attributes, methods, relationships |
| `gantt_chart.md` | `materials/documentation/` | 60-day development schedule in 4 sprints |
| `complete_class_diagram.mmd` | `materials/documentation/diagrams/` | Mermaid code for full class diagram |

### Deleted Redundant Files
- `class_diagram.md`
- `class_diagram_mermaid.md`
- `class_diagram_core.drawio`
- `erd_reference.md`
- `supabase_setup_instructions.md`
- `conversation_summary_erd_to_class_diagram.md`

---

## Use Case Diagram

### Simplified Structure (10 Use Cases for Student + Leader)

**Student (6 Use Cases)**:
1. Manage Account
2. Manage Clubs
3. Manage Events
4. Manage Socials
5. View Participation
6. Chat with AI

**Club Leader (inherits Student + 4 Use Cases)**:
7. Manage Members
8. Manage Club Content
9. Check-in Students
10. View Analytics

---

## Use Case Descriptions Format

Use Case Descriptions follow this template:
- USE CASE NAME
- USE CASE DESCRIPTION
- PRE-CONDITION
- POST-CONDITION
- **BASIC FLOW** (two columns: Actor | System)
- **ALTERNATE FLOW** (A1, A2, etc.)
- **MESSAGE [M]** (system messages)
- **CONSTRAINT [C]** (business rules)

**Important**: Flow does NOT start with "user navigates to page" - it starts with system displaying/prompting.

5 Use Case Descriptions were created for:
1. UC01: Manage Account (Login)
2. UC02: Manage Clubs (Apply)
3. UC03: Manage Events (Register)
4. UC04: Manage Socials (Comment)
5. UC05: Check-in Students

---

## Activity Diagrams

Activity diagrams use **swimlanes** format:
- Two columns: System | User (or Leader)
- Rounded rectangles for actions
- Diamonds for decisions
- Filled circle for start, bullseye for end

5 Activity Diagrams were created matching the Use Cases above.

---

## Gantt Chart (60 Days, 4 Sprints)

| Sprint | Days | Focus |
|--------|------|-------|
| Sprint 1 | 1-15 | Auth, Profile, Club Discovery, AI Advisor |
| Sprint 2 | 16-30 | Events, Registration, Waitlist, QR Check-in |
| Sprint 3 | 31-45 | Leader Dashboard, Members, Applications, Event Creation |
| Sprint 4 | 46-60 | Analytics, Reports, Content Moderation, Polish |

Tasks have **overlapping** schedules (not purely linear) for realistic parallel development.

---

## Wireframes Generated

6 wireframe images were generated:
1. Login Screen
2. Home Screen (with bottom nav)
3. Club Detail Screen
4. Club Application Form
5. Event Detail Screen
6. Digital ID (QR Code) Screen

Location: Saved in artifacts directory.

---

## Feature Descriptions (Report-Ready)

### Discovery Feed
Central hub for exploring clubs and events. Displays personalized recommendations based on interests, faculty, and history. Supports category filtering, keyword search, and AI-powered suggestions.

### Event Registration
Single-tap registration with real-time capacity indicator. Automatic waitlist with queue position. Conflict detection for overlapping events. Auto-promotion when spots open.

### Digital ID
Unique QR code per student for event check-in. Displays student name, ID, and university. Leaders scan QR to verify registration and mark attendance instantly.

---

## Architecture Highlights

### Security Design
1. **Authentication**: Supabase Auth with JWT tokens
2. **Authorization**: Row Level Security (RLS) on all tables
3. **RBAC**: Role-based access via membership table, not profile role field
4. **Data Privacy**: AI chat is local-only, ephemeral
5. **Content Moderation**: TFLite ML for comment filtering
6. **API Security**: HTTPS, API keys, rate limiting

### Suggested Architecture Improvements
- Add explicit RLS labels in diagrams
- Add Push Notifications (FCM)
- Move "Venue Conflicting Engine" to server-side
- Add monitoring, CDN, backup for production

---

## Key Business Rules

1. Maximum 3 clubs per student (configurable)
2. Waitlist auto-promotes when spot opens
3. Club health score calculated monthly (0-100)
4. Applications expire after 30 days if not reviewed
5. Badges can be stackable (count) or one-time
6. Emergency mode can disable all events system-wide
7. Posts can be pinned for X days (not until specific date)
8. Comments flagged by ML are held for review

---

## What's NOT in Scope (Teammate's Part)

- Admin web dashboard
- Event/venue approval UI
- Club suspension/activation
- System-wide emergency controls
- Activity log viewer
- Report review interface

---

## Next Steps (Development Phase)

1. **Set up Flutter project structure** with Riverpod
2. **Configure Supabase** with schema from class_specifications.md
3. **Implement auth flow** (Sprint 1)
4. **Build club discovery** (Sprint 1)
5. **Build event registration** (Sprint 2)
6. **Build QR check-in** (Sprint 2)
7. **Build leader dashboard** (Sprint 3)
8. **Build analytics** (Sprint 4)

---

## Contact / Reference

- Primary documentation: `materials/documentation/class_specifications.md`
- Gantt chart: `materials/documentation/gantt_chart.md`
- This context file: `materials/documentation/CONVERSATION_CONTEXT.md`

---

*This summary was created to help future AI chat sessions understand the full context of CLUBSO project decisions and documentation.*
