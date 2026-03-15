# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

CLUBSO is a **university co-curricular club management ecosystem** — a single Flutter codebase that produces two distinct apps from the same project:

- **Mobile app (iOS/Android)** — for **students and club leaders**. Students discover clubs, join via applications, attend events (QR check-in), earn badges, view social feeds (posts + moments), and chat with an on-device AI assistant. Club leaders (president, VP, secretary, treasurer, committee) manage their club, create events, approve applications, and handle leadership transfers.
- **Web app (Flutter Web)** — for **university admins**. Admins approve/reject club registrations, manage event scheduling and venue conflicts, moderate flagged content, view system-wide analytics (club health scores, participation), broadcast announcements, and handle reports.

Platform separation is enforced at the router level via `kIsWeb` (compile-time constant) — web users are forced to `/admin` routes, mobile users are blocked from them. This is not bypassable since `kIsWeb` is determined at compile time, not at runtime.

The entire system is **multi-tenant by university** — all data (clubs, students, events) is scoped to a university, identified by email domain during registration (e.g., `@tarumt.edu.my` maps to TAR UMT).

Backend is **Supabase** (Auth with OTP email verification, PostgreSQL with Row-Level Security, Storage for avatars/documents/images, Realtime subscriptions, Edge Functions).

## Build & Run Commands

```bash
# Run on connected device/simulator
flutter run

# Run on web (admin dashboard)
flutter run -d chrome

# Run tests
flutter test

# Run a specific test file
flutter test test/edge/tflite_moderator_test.dart

# Analyze code
flutter analyze

# Get dependencies
flutter pub get
```

## Architecture

### Feature-First Structure

```
lib/
├── main.dart              # Entry point (Supabase init → ProviderScope → ClubsoApp)
├── app.dart               # Root MaterialApp with GoRouter
├── core/                  # Shared infrastructure
│   ├── constants/         # AppConstants (business rules), SupabaseConfig, Tables
│   ├── router/            # GoRouter with platform-based guards and auth redirects
│   ├── services/          # SupabaseService singleton, AuthService
│   ├── theme/             # AppColors, AppTypography, AppTheme (light+dark)
│   ├── models/            # Core domain models (ProfileModel, EventModel)
│   ├── errors/            # Sealed exception hierarchy (AppException → Auth/Network/Validation/Data)
│   └── extensions/        # Dart extensions
├── features/
│   ├── mobile/            # Student app: home, club, event, social, profile, badges, notification, ai_assistant
│   ├── admin/             # Admin dashboard: dashboard, club_registry, event_management, analytics, moderation, communication, reporting
│   └── shared/            # Cross-platform: auth (registration wizard, login)
├── edge/                  # On-device AI/ML
│   ├── tflite_moderator/  # Content moderation (text regex + TFLite image inference)
│   ├── health_score/      # Club activity scoring algorithm
│   └── venue_engine/      # Venue conflict detection (O(n log n))
└── shared/                # Shared UI widgets and models
```

### Feature Module Pattern

Each feature follows:
```
feature_name/
├── models/         # Freezed data classes
├── repositories/   # Data layer wrapping Supabase calls
├── providers/      # Riverpod state management
├── screens/        # UI pages
└── widgets/        # Feature-specific components
```

Barrel exports (`providers.dart`, `screens.dart`, `widgets.dart`) are used within each subdirectory.

### State Management

**Riverpod** with the Notifier pattern and **Freezed** immutable state classes:

```dart
// Provider declaration
final fooControllerProvider = NotifierProvider<FooController, FooState>(...);

// Controller
class FooController extends Notifier<FooState> {
  @override
  FooState build() => const FooState();
  void update(value) => state = state.copyWith(field: value);
}
```

### Routing

GoRouter with authentication guards in `core/router/app_router.dart`:
- Unauthenticated → `/login`
- Authenticated but no profile → `/register` (7-step wizard)
- Web → admin routes only; Mobile → student routes only
- Bottom navigation shell for mobile (Home, Discover, Profile)

### Data Layer

Repository pattern over Supabase. Use `Tables` constants for table names and `SupabaseService` singleton for client access:

```dart
SupabaseService.from(Tables.club).select();
```

Database schema: 28 tables across 5 domains (Core, Club, Event, Social, Gamification, Admin). Full schema documented in `materials/documentation/SPEC_DATABASE.md`.


### Error Handling

Sealed `AppException` hierarchy with named constructors: `AuthException`, `NetworkException`, `ValidationException`, `DataException`, `RepositoryException`.

## Key Conventions

- **Theme colors**: Use `AppColors` constants. Never use raw `#FFFFFF` or `#000000`.
- **Font**: Pretendard (9 weights, 100-900). Use `AppTypography` for text styles.
- **UI radius**: Cards 16px, buttons/inputs 12px.
- **Table names**: Always use `Tables.*` constants, never hardcode strings.
- **Business rules**: Defined in `AppConstants` (e.g., max 3 clubs per student, 14-day app expiry).
- **Storage buckets**: `avatars`, `documents`, `club-images`, `event-images`, `moments`.
- **Linting**: `flutter_lints` (extends `package:flutter_lints/flutter.yaml`).

## Domain Knowledge — Specification Reference

All feature behavior, business rules, entity relationships, and UI flows are specified in `materials/documentation/`. **Read the relevant spec before implementing or modifying any feature.** These are the source of truth for how the system should work.

### System-Level Specs (in `materials/documentation/`)

| File | What it covers |
|------|---------------|
| `SPEC_DATABASE.md` | Complete PostgreSQL schema — 22 tables across 5 domains (Core, Club, Event, Social, Gamification, Admin). Column types, constraints, foreign keys, triggers (e.g., auto-create profile on signup). Multi-tenant via `university_id` scoping. |
| `SPEC_CLASSES.md` | Full class diagram — 30+ classes across 7 domains with attributes, methods, and business logic. Maps DB tables to Dart classes. Includes lookup tables (ClubCategory, EventCategory, BadgeType, VenueType). Key decision: volunteer opportunities are modeled as `Event` with `eventType: volunteer`, not a separate class. |
| `SPEC_SECURITY_RLS.md` | Row-Level Security policies for all tables. Currently **disabled for development** — contains the SQL migration to re-enable for production. |
| `SPEC_SECURITY_PLATFORM.md` | How `kIsWeb` enforces web=admin-only, mobile=student-only at the router. Includes the exact redirect logic code. |
| `SPEC_DESIGN.md` | UI/UX design system — same content as `color_guidelines.md`. Brand color (#8AB8A0) used sparingly (Vercel-style). Semantic color rules: danger=red, info=blue, success=green, award=gold. Never place blue next to green. |
| `color_guidelines.md` | Color palette rules — never use raw #FFFFFF/#000000, always use AppColors. Full hex table for brand, semantic, and neutral colors. |
| `STRUCTURE.md` | Folder architecture rationale — feature-first (domain-driven), single project (not monorepo), inner feature pattern (models/repositories/providers/screens/widgets). |
| `ISSUE_REGISTRATION.md` | Handover doc for the registration flow rewrite. Documents two failed approaches (custom OTP via Resend, and a broken rewrite) before settling on Supabase's built-in OTP. Read this before touching the auth/registration flow. |

### Feature Specs (in `materials/documentation/specification (ET)/`)

These define **every user-facing feature** — screens, interactions, validation rules, state transitions, edge cases, and error handling. Each one covers both the student/leader side and the admin side where applicable.

| File | Domain | What it specifies |
|------|--------|-------------------|
| `account managemet specs.md` | Core | Registration wizard (7 steps: email → OTP → name → password → university detection → academic info → interests). Login flow (email+password, 5-attempt lockout, 5-min cooldown). Profile management, avatar upload (5MB max), notification preferences. |
| `user_management_spec.md` | Core | Same content as account management spec (revised v2.0). Profile editing, deactivation, showcase badges (max 3). |
| `club_management_spec.md` | Club | Club discovery, search, filtering. Join application flow (14-day expiry, 7-day response window). Club roles: member → committee → secretary/treasurer → vice_president → president. Leadership transfer with 2FA. Max 3 clubs per student. Club documents (constitution, reports, 10MB max). |
| `event_management_spec.md` | Event | Event lifecycle: draft → pending_approval → approved → published → [delayed] → completed/cancelled. Two types: regular (QR check-in) and volunteer (manual marking). Venue booking with conflict detection (15-min buffer). Check-in buffer: 30 min before/after. Registration capacity management. |
| `social_spec.md` | Social | Main feed (home tab default). Post types: announcement, update, gallery, poll. Comments on posts. MomentBucket: shared photo albums for events. Content reporting/flagging by students. On-device content moderation (text + image) before posting. |
| `badges_spec.md` | Gamification | Badge sources: event attendance, committee service, club achievements, system milestones. Auto-awarded based on activity. Showcase on profile (max 3). BadgeType categories for grouping. |
| `ai_assistant_spec.md` | AI | RAG-based conversational assistant. Privacy-first: all chat stored locally on device only, never synced to cloud. Session-based deletion. Anonymized context for personalization. Recommends clubs and events. |
| `notification_spec.md` | Notification | Trigger-based notifications: event reminders (24h + 1h before), application status changes, badge earned, event cancelled/delayed. In-app delivery via NotificationRecipient tracking. |
| `analytics_spec.md` | Analytics | Club health score algorithm: events (40%), active members (40%), posts/social (20%). ParticipationSummary for student co-curricular portfolio. Admin-facing system-wide usage stats. |

### Admin Portal Context (in `materials/documentation/specification (CY)/`)

| File | What it covers |
|------|---------------|
| `admin login context.md` | Cross-team handover doc for the admin portal. Shows how mobile app and admin portal share the same Supabase backend. Admin auth flow, dashboard layout, and the relationship between admin features and the shared database. |

### Visual References (in `materials/documentation/uml/`)

- `full_uml.png` — Complete class diagram
- Individual entity ERDs: `club.png`, `event.png`, `student.png`, `profile.png`, `venue.png`, `post.png`, `badge.png`, `notification.png`, and 20+ more
- `materials/documentation/diagrams/complete_class_diagram.mmd` — Mermaid source for the full class diagram
