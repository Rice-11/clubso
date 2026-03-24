# Project Overview

CLUBSO is a **university co-curricular club management ecosystem** — a single Flutter codebase that produces two distinct apps:

- **Mobile app (iOS/Android)** — for **students and club leaders**. Students discover clubs, join via applications, attend events (QR check-in), earn badges, view social feeds (posts + moments), and chat with an on-device AI assistant. Club leaders (president, VP, secretary, treasurer, committee) manage their club, create events, approve applications, and handle leadership transfers.
- **Web app (Flutter Web)** — for **university admins**. Admins approve/reject club registrations, manage event scheduling and venue conflicts, moderate flagged content, view system-wide analytics (club health scores, participation), broadcast announcements, and handle reports.

Platform separation is enforced at the router level via `kIsWeb` (compile-time constant) — web users are forced to `/admin` routes, mobile users are blocked from them. This is not bypassable at runtime.

The system is **multi-tenant by university** — all data is scoped to a university, identified by email domain during registration (e.g., `@tarumt.edu.my` → TAR UMT).

Backend is **Supabase** (Auth with OTP email verification, PostgreSQL with Row-Level Security, Storage, Realtime, Edge Functions).

---

## Current State

- **RLS is disabled for development** — see `SPEC_SECURITY_RLS.md` for the production SQL migration.
- **Audit coverage is ~70%** — critical bugs and missing features are tracked in `materials/documentation/AUDIT_REPORT.md`. **Read this before starting any task.** It contains 5 blocking issues, 7 important gaps, and a prioritized fix order.
- The `(CY)` spec folder contains the latest admin portal revision; for student-facing features, use the `(ET)` folder.

---

## Hard Rules — Never Violate

These are non-negotiable. When in doubt, follow these over any general Flutter/Dart convention.

- **Never call `supabase.from(...)` directly.** Always use `SupabaseService.from(...)`.
- **Never hardcode table names.** Use `Tables.*` constants (defined in `core/constants/`).
- **Never use raw colors** (`Color(0xFF...)`, `#FFFFFF`). Always use `AppColors.*`.
- **Never use raw text styles.** Use `AppTypography.*`.
- **Never use `setState` in feature screens.** State management is Riverpod only.
- **Never return `Map<String, dynamic>` from a repository.** Always return typed model classes.
- **Never import a provider file directly across feature boundaries.** Use the feature barrel file (e.g., `features/mobile/event/providers.dart`).
- **Never access `supabase.auth` directly.** Use `AuthService`.
- **Never construct Supabase Storage URLs manually.** Use the storage service abstraction.

---

## Resolution Priority

When specifications conflict, or when code diverges from spec: **Spec files > `AUDIT_REPORT.md` > existing code > general Flutter conventions.**

For overlapping specs, `user_management_spec.md` is the revised v2.0 of `account management specs.md` — prefer the former. The `(CY)` folder is the latest revision for admin portal features.

---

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

---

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

### State Management — Riverpod

Use the **Notifier pattern** with **Freezed** immutable state classes:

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

**Usage rules:**
- `ref.watch` in `build()` — for reactive state.
- `ref.read` in callbacks and event handlers only — never in `build()`.
- Cancel Realtime subscriptions in the Notifier's `dispose` or widget's `dispose`.

### Routing

GoRouter with authentication guards in `core/router/app_router.dart`:
- Unauthenticated → `/login`
- Authenticated but no profile → `/register` (7-step wizard)
- Web → admin routes only; Mobile → student routes only
- Bottom navigation shell for mobile (Home, Discover, Profile)

### Data Layer — Repository Pattern

Wrap all Supabase calls behind repositories. Use `Tables` constants and `SupabaseService` singleton:

```dart
// Correct
final data = await SupabaseService.from(Tables.club).select();
return data.map((e) => ClubModel.fromJson(e)).toList();

// Wrong — never do either of these
supabase.from('clubs').select();                   // raw client + hardcoded string
return data;                                        // untyped map
```

**Error handling in repositories:**
```dart
try {
  // Supabase call
} on PostgrestException catch (e) {
  throw DataException(message: e.message);
} catch (e) {
  throw RepositoryException(message: e.toString());
}
```

Always rethrow as the appropriate `AppException` subclass — never let raw Supabase or Dart exceptions bubble to the UI.

### Error Handling

Sealed `AppException` hierarchy with named constructors:
- `AuthException` — auth failures, OTP errors, lockout
- `NetworkException` — connectivity issues
- `ValidationException` — input validation failures
- `DataException` — Supabase/PostgREST query errors
- `RepositoryException` — generic repository-level errors

---

## Key Conventions

- **Theme colors**: `AppColors.*` — never raw hex or `Color(0xFF...)`.
- **Font**: Pretendard (9 weights, 100–900). Use `AppTypography` for all text styles.
- **UI radius**: Cards 16px, buttons/inputs 12px.
- **Table names**: `Tables.*` constants only.
- **Business rules**: Defined in `AppConstants` (e.g., max 3 clubs per student, 14-day app expiry, 30-min check-in buffer).
- **Storage buckets**: `avatars`, `documents`, `club-images`, `event-images`, `moments`.
- **Linting**: `flutter_lints` (extends `package:flutter_lints/flutter.yaml`).

---

## Testing

- Unit and widget tests live in `test/`. Mirror the `lib/` structure.
- Widget tests must use `ProviderScope` with overrides for mocked repositories.
- **Never write tests that call the real Supabase backend.** Mock at the repository layer.
- The TFLite moderator has a dedicated test: `test/edge/tflite_moderator_test.dart`.
- The `HealthScoreEngine` spec weights are **40% events / 40% active members / 20% posts** (see `AUDIT_REPORT.md` issue #18 — the current code is wrong and uses 30/40/30).

---

## Domain Knowledge — Specification Reference

All feature behavior, business rules, entity relationships, and UI flows are specified in `materials/documentation/`. **Read the relevant spec before implementing or modifying any feature.**

### System-Level Specs (`materials/documentation/`)

| File | What it covers |
|------|----------------|
| `SPEC_DATABASE.md` | Complete PostgreSQL schema — 28 tables across 5 domains (Core, Club, Event, Social, Gamification, Admin). Column types, constraints, foreign keys, triggers (e.g., auto-create profile on signup). Multi-tenant via `university_id`. |
| `SPEC_CLASSES.md` | Full class diagram — 30+ classes across 7 domains with attributes, methods, and business logic. Maps DB tables to Dart classes. Volunteer opportunities are modeled as `Event` with `eventType: volunteer`, not a separate class. |
| `SPEC_SECURITY_RLS.md` | Row-Level Security policies for all tables. Currently **disabled for development** — contains the SQL migration to re-enable for production. |
| `SPEC_SECURITY_PLATFORM.md` | How `kIsWeb` enforces web=admin-only, mobile=student-only at the router. Includes the exact redirect logic. |
| `SPEC_DESIGN.md` | UI/UX design system. Brand color (#8AB8A0) used sparingly (Vercel-style). Semantic colors: danger=red, info=blue, success=green, award=gold. Never place blue next to green. |
| `color_guidelines.md` | Full hex table for brand, semantic, and neutral colors. Always use `AppColors` — never raw hex. |
| `STRUCTURE.md` | Folder architecture rationale — feature-first (domain-driven), single project, inner feature pattern. |
| `ISSUE_REGISTRATION.md` | Handover doc for the registration flow. Documents two failed approaches (custom OTP via Resend, broken rewrite) before settling on Supabase built-in OTP. **Read before touching auth/registration.** |
| `AUDIT_REPORT.md` | Known bugs, spec gaps, and a prioritized fix order. **Read before starting any task.** |

### Feature Specs (`materials/documentation/specification (ET)/`)

| File | Domain | What it specifies |
|------|--------|-------------------|
| `user_management_spec.md` | Core | Registration wizard (7 steps: email → OTP → name → password → university detection → academic info → interests). Login (email+password, 5-attempt lockout, 5-min cooldown). Profile management, avatar upload (5MB max), notification preferences, showcase badges (max 3). **v2.0 — prefer over `account management specs.md`.** |
| `club_management_spec.md` | Club | Club discovery, search, filtering. Join application flow (14-day expiry, 7-day response window). Roles: member → committee → secretary/treasurer → vice_president → president. Leadership transfer with 2FA. Max 3 clubs per student. Club documents (constitution, reports, 10MB max). |
| `event_management_spec.md` | Event | Event lifecycle: draft → pending_approval → approved → published → [delayed] → completed/cancelled. Regular (QR check-in) and volunteer (manual marking) types. Venue booking with conflict detection (15-min buffer). Check-in buffer: 30 min before/after. Includes offline check-in requirement (not yet implemented — see AUDIT_REPORT #5). |
| `social_spec.md` | Social | Main feed. Post types: announcement, update, gallery, poll. Comments. MomentBucket shared photo albums. Content reporting. On-device moderation (text + image) before posting. |
| `badges_spec.md` | Gamification | Badge sources: event attendance, committee service, club achievements, milestones. Auto-awarded. Stackable badges track count. Showcase on profile (max 3). |
| `ai_assistant_spec.md` | AI | RAG-based assistant. Privacy-first: all chat stored locally only (SharedPreferences), never synced. Session-based deletion. < 3-second response SLA. 50-message session cap with warning at 45. |
| `notification_spec.md` | Notification | 9 trigger types: event reminders (24h + 1h before), application status, badge earned, event cancelled/delayed, waitlist, announcement, emergency. Emergency cannot be disabled. |
| `analytics_spec.md` | Analytics | Club health score: **events 40%, active members 40%, posts 20%**. Tiers: Healthy / At Risk / Ghost. Admin-facing system-wide usage stats. ParticipationSummary for student portfolio. |

### Admin Portal Context (`materials/documentation/specification (CY)/`)

| File | What it covers |
|------|----------------|
| `admin login context.md` | Cross-team handover doc for the admin portal. Mobile app and admin portal share the same Supabase backend. Admin auth flow, dashboard layout, relationship to shared database. |

### Visual References (`materials/documentation/uml/`)

- `full_uml.png` — Complete class diagram
- Individual ERDs: `club.png`, `event.png`, `student.png`, `profile.png`, `venue.png`, `post.png`, `badge.png`, `notification.png`, and 20+ more
- `materials/documentation/diagrams/complete_class_diagram.mmd` — Mermaid source for the full class diagram
