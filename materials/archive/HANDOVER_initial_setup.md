# CLUBSO Project Handover - Folder Structure Setup

**Last Updated:** 2026-01-30  
**Last Commit:** `94349f2` - "folder structure setup with summary"

---

## Project Overview

**CLUBSO** is a university club management system with two applications:
- **📱 Mobile App** (Flutter iOS/Android) - For students
- **🖥️ Admin Dashboard** (Flutter Web) - For university administrators

Both apps share a single codebase and Supabase backend.

---

## What Was Completed

### ✅ Folder Structure Created

```
lib/
├── core/                    # Shared infrastructure
│   ├── constants/
│   ├── errors/
│   ├── extensions/
│   ├── router/
│   ├── services/
│   ├── theme/
│   ├── utils/
│   └── widgets/
│
├── features/
│   ├── mobile/              # ET's domain (8 features)
│   │   ├── home/
│   │   ├── profile/
│   │   ├── club/
│   │   ├── event/
│   │   ├── social/
│   │   ├── gamification/
│   │   ├── notification/
│   │   └── ai_assistant/
│   │
│   ├── admin/               # CY's domain (7 features)
│   │   ├── dashboard/
│   │   ├── club_registry/
│   │   ├── event_management/
│   │   ├── analytics/
│   │   ├── moderation/
│   │   ├── communication/
│   │   └── reporting/
│   │
│   └── shared/
│       └── auth/            # Both developers share
│
├── edge/                    # Edge computing algorithms
│   ├── tflite_moderator/    # Content moderation AI
│   ├── venue_engine/        # Venue conflict detection
│   └── health_score/        # Club health algorithm
│
└── shared/
    ├── models/
    └── widgets/
```

Each feature contains: `models/`, `repositories/`, `providers/`, `screens/`, `widgets/`

**94 placeholder Dart files** were created as barrel files.

---

## What Needs To Be Done Next

### 🔧 Immediate Next Steps (Core Setup)

1. **Update `pubspec.yaml`** with dependencies:
   - `supabase_flutter: ^2.8.0`
   - `flutter_riverpod: ^2.5.1`
   - `go_router: ^14.6.2`
   - `freezed_annotation`, `json_annotation`
   - Dev: `build_runner`, `freezed`, `json_serializable`

2. **Create `lib/main.dart`**:
   - Initialize Supabase
   - Wrap app with `ProviderScope` (Riverpod)

3. **Create `lib/app.dart`**:
   - Root `MaterialApp` widget
   - Theme configuration
   - Router setup

4. **Create `lib/core/constants/supabase_constants.dart`**:
   - Supabase URL and anon key

5. **Create `lib/core/services/supabase_service.dart`**:
   - Singleton wrapper for Supabase client access

---

## Key Technical Decisions

| Decision | Choice |
|----------|--------|
| Project structure | Single project (Option A), not monorepo |
| Feature organization | Sub-folders (`features/mobile/`, `features/admin/`) |
| State management | Riverpod |
| Routing | GoRouter |
| Backend | Supabase (PostgreSQL, Auth, Storage, Realtime) |
| Code generation | Freezed + JSON Serializable |

---

## Team Ownership

| Owner | Features |
|-------|----------|
| **ET (Mobile)** | home, profile, club, event, social, gamification, notification, ai_assistant |
| **CY (Admin)** | dashboard, club_registry, event_management, analytics, moderation, communication, reporting |
| **Both** | auth |

---

## TFLite Content Moderator Notes

- Runs on **mobile side** (not admin dashboard)
- Use **singleton pattern** - initialize once at app startup
- Run moderation on **"Send" button tap**, NOT on every keystroke
- Flagged content is reported to admin dashboard for review

---

## How to Run

```bash
# Mobile (iOS/Android)
flutter run

# Admin Dashboard (Web)
flutter run -d chrome
```

---

## Important Files to Reference

| File | Purpose |
|------|---------|
| `materials/documentation/folder_structure_summary.md` | Full structure documentation |
| `materials/documentation/file_structure_.md` | Original architecture reference |
| `materials/documentation/Proposal 9-12-2025.txt` | Admin dashboard proposal |
| `materials/documentation/Form 2_Proposal 1-12-2025 10.13.txt` | Mobile app proposal |

---

## Supabase Project

The project uses an existing Supabase backend. The user will need to provide:
- Supabase project URL
- Supabase anon key

---

## Architecture Reference

The system follows a **3-tier architecture**:
- **Presentation**: Mobile App, Admin Dashboard
- **Logic (Edge)**: TFLite Moderator, Venue Engine, Health Score
- **Logic (Cloud)**: API Gateway, Auth Service, Realtime Engine
- **Data**: PostgreSQL (Supabase), Cloud Storage, External LLM
