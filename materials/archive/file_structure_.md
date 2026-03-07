# CLUBSO File Structure Implementation Guide

> **Purpose**: Context document for implementing the Flutter project folder structure  
> **Target**: New chatbot/developer  
> **Last Updated**: 2026-01-29

---

## 1. Project Overview

**CLUBSO** is a dual-pillar university club management system:
- **Mobile App** (Flutter) - For students and club leaders
- **Web Admin Portal** (Separate developer) - For university admins

**This document focuses on the Mobile App.**

### Tech Stack
| Component | Technology |
|-----------|------------|
| Framework | Flutter (Dart) |
| Backend | Supabase (Auth, Database, Storage) |
| State Management | Riverpod |
| Routing | GoRouter |
| Code Generation | Freezed, JSON Serializable |

---

## 2. Architecture Decision

### Feature-First (Domain-Driven) Structure

We use **Feature-First** architecture, NOT layer-based. Each feature contains its own models, repositories, providers, and screens.

**Why Feature-First?**
- Better scalability for 30+ classes across 7 domains
- Easier navigation (all club-related code in `/features/club/`)
- Team-friendly (developers work on isolated features)
- Matches UML domain structure from design docs

---

## 3. Target Folder Structure

```
lib/
├── main.dart                    # App entry point
├── app.dart                     # Root widget (MaterialApp.router)
│
├── core/                        # Shared infrastructure
│   ├── constants/               # App-wide constants
│   │   └── app_constants.dart
│   ├── theme/                   # Global theming
│   │   └── app_theme.dart
│   ├── router/                  # Navigation setup
│   │   └── app_router.dart
│   ├── services/                # Cross-cutting services
│   │   └── supabase_service.dart
│   ├── utils/                   # Helper functions
│   ├── widgets/                 # Reusable UI components
│   └── errors/                  # Error handling
│
├── features/                    # Domain-organized features
│   ├── auth/                    # [Core Domain] Authentication, Profile, Student
│   │   ├── models/
│   │   ├── repositories/
│   │   ├── providers/
│   │   └── screens/
│   │
│   ├── club/                    # [Club Domain] Club, Membership, Application
│   │   ├── models/
│   │   ├── repositories/
│   │   ├── providers/
│   │   └── screens/
│   │
│   ├── event/                   # [Event Domain] Event, Registration, Venue
│   │   ├── models/
│   │   ├── repositories/
│   │   ├── providers/
│   │   └── screens/
│   │
│   ├── social/                  # [Social Domain] Post, Comment, MomentBucket
│   │   ├── models/
│   │   ├── repositories/
│   │   ├── providers/
│   │   └── screens/
│   │
│   ├── gamification/            # [Gamification Domain] Badge, EarnedBadge
│   │   ├── models/
│   │   ├── repositories/
│   │   ├── providers/
│   │   └── screens/
│   │
│   ├── notification/            # [Admin Domain - Notifications]
│   │   ├── models/
│   │   ├── repositories/
│   │   ├── providers/
│   │   └── screens/
│   │
│   ├── safety/                  # [Admin Domain - Reporting] Report, ActivityLog
│   │   ├── models/
│   │   ├── repositories/
│   │   ├── providers/
│   │   └── screens/
│   │
│   └── ai_assistant/            # [AI Domain] ChatSession, ChatMessage
│       ├── models/
│       ├── repositories/
│       ├── providers/
│       └── screens/
│
└── shared/                      # Cross-feature shared items
    ├── models/                  # Lookup tables (categories, types)
    └── widgets/                 # Shared UI components
```

---

## 4. Domain-to-Feature Mapping

From UML class diagram (`materials/documentation/diagrams/complete_class_diagram.mmd`):

| UML Domain | Feature Folder | Key Classes |
|------------|----------------|-------------|
| Core Domain | `auth/` | Profile, Student, University |
| Club Domain | `club/` | Club, ClubMembership, ClubApplication, ClubDocument, LeadershipTransfer |
| Event Domain | `event/` | Event, EventRegistration, Venue, VenueBooking |
| Social Domain | `social/` | Post, Comment, MomentBucket |
| Gamification Domain | `gamification/` | Badge, BadgeType, EarnedBadge |
| Admin Domain | `notification/` + `safety/` | Notification, NotificationRecipient, Report, ActivityLog |
| AI Assistant Domain | `ai_assistant/` | ChatSession, ChatMessage |
| Lookup Domain | `shared/` | Categories, Types, Enums |

---

## 5. Key Files to Create

### Priority 1: Core Files

| File | Purpose |
|------|---------|
| `lib/main.dart` | Initialize Supabase, run App |
| `lib/app.dart` | ProviderScope, MaterialApp.router |
| `lib/core/router/app_router.dart` | GoRouter configuration |
| `lib/core/theme/app_theme.dart` | Colors, typography, themes |
| `lib/core/services/supabase_service.dart` | Supabase client wrapper |

### Priority 2: Auth Feature (Login/Register)

| File | Purpose |
|------|---------|
| `features/auth/models/profile.dart` | Profile model (Freezed) |
| `features/auth/models/student.dart` | Student model (Freezed) |
| `features/auth/repositories/auth_repository.dart` | Supabase Auth calls |
| `features/auth/providers/auth_provider.dart` | Riverpod state |
| `features/auth/screens/login_screen.dart` | Login UI |
| `features/auth/screens/register_screen.dart` | Registration wizard |

---

## 6. Important References

### Documentation Files
| File | Location | Purpose |
|------|----------|---------|
| Class Specifications | `materials/documentation/class_specifications.md` | All 30+ classes with attributes/methods |
| UML Class Diagram | `materials/documentation/diagrams/complete_class_diagram.mmd` | Visual class relationships |
| Context Summary | `materials/documentation/CONVERSATION_CONTEXT.md` | Project overview |
| User Management Spec | `materials/documentation/specification (ET)/account managemet specs.md` | Auth flows |
| Club Management Spec | `materials/documentation/specification (ET)/club_management_spec.md` | Club flows |

### Existing Handover Docs
- `materials/documentation/PROJECT_HANDOVER_SUMMARY.md` - States `lib/` needs reconstruction

---

## 7. Dependencies (pubspec.yaml)

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.4.9
  go_router: ^14.0.0
  supabase_flutter: ^2.3.0
  freezed_annotation: ^2.4.1
  json_annotation: ^4.8.1
  flutter_animate: ^4.3.0
  google_fonts: ^6.1.0

dev_dependencies:
  freezed: ^2.4.6
  json_serializable: ^6.7.1
  build_runner: ^2.4.8
```

---

## 8. Quick Start Commands

```bash
# Get dependencies
flutter pub get

# Generate Freezed/JSON code
dart run build_runner build --delete-conflicting-outputs

# Run analyzer
flutter analyze

# Run app
flutter run
```

---

## 9. Supabase Configuration

Environment variables needed:
```dart
// lib/core/constants/app_constants.dart
class AppConstants {
  static const supabaseUrl = 'YOUR_SUPABASE_URL';
  static const supabaseAnonKey = 'YOUR_ANON_KEY';
}
```

> **Note**: Get actual values from Supabase dashboard or `.env` file.

---

## 10. Current State

- `lib/` folder is mostly empty (needs reconstruction)
- Supabase backend exists with 28+ tables
- Documentation is complete (class specs, UML, specs)

**Your task**: Recreate the folder structure and implement features following this guide.

---

*For questions, refer to the specification documents in `materials/documentation/`.*
