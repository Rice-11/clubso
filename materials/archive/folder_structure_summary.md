# CLUBSO Folder Structure - Conversation Summary

**Date:** 2026-01-29  
**Commit:** `0215ddb` - "folder structure setup"

---

## What Was Accomplished

### 1. Analyzed Existing Project
- Reviewed the existing Flutter project structure
- Examined the 3-tier architecture diagram (Presentation → Logic → Data)
- Identified edge computing requirements (TFLite, Venue Engine, Health Score)

### 2. Evaluated Two Approaches

| Option | Description | Verdict |
|--------|-------------|---------|
| **Option A** | Single project with organized `lib/` folder | ✅ **Selected** |
| **Option B** | Monorepo with separate `apps/mobile/` and `apps/admin_dashboard/` | Rejected (too complex) |

### 3. Chose Feature Organization

| Option | Description | Verdict |
|--------|-------------|---------|
| Suffix naming | `club_et/`, `analytics_cy/` | Rejected |
| **Sub-folders** | `features/mobile/`, `features/admin/` | ✅ **Selected** |

---

## Final Folder Structure

```
lib/
├── core/                    # Shared infrastructure (8 folders)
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
│   └── shared/              # Both developers
│       └── auth/
│
├── edge/                    # Edge computing algorithms
│   ├── tflite_moderator/    # Content moderation (runs on mobile)
│   ├── venue_engine/        # Venue conflict detection (admin)
│   └── health_score/        # Club health algorithm (admin)
│
└── shared/
    ├── models/              # Shared data models
    └── widgets/             # Reusable UI components

assets/
└── ml_models/               # TFLite model files
```

---

## Key Decisions Made

### TFLite Content Moderator
- **Runs on mobile side** (not admin dashboard)
- **Singleton pattern** recommended - initialize once at app startup
- **Run moderation on "Send" button tap**, NOT on every keystroke
- Reports flagged content to admin dashboard for review

### Feature Each Subfolder Contains
```
feature_name/
├── models/
├── repositories/
├── providers/
├── screens/
└── widgets/
```

### How to Run
```bash
# Mobile (iOS/Android)
flutter run

# Admin Dashboard (Web)
flutter run -d chrome
```

---

## Stats

- **94 Dart files** created (placeholder barrel files)
- **16 features** total
- **110 files** committed
- **3 edge algorithms** set up

---

## Feature Ownership

| Owner | Features |
|-------|----------|
| **ET (Mobile)** | home, profile, club, event, social, gamification, notification, ai_assistant |
| **CY (Admin)** | dashboard, club_registry, event_management, analytics, moderation, communication, reporting |
| **Both** | auth (in shared/) |

---

## Next Steps

1. Set up `pubspec.yaml` with required dependencies (Riverpod, GoRouter, Supabase, etc.)
2. Implement `main.dart` with platform detection
3. Set up routing in `core/router/`
4. Begin implementing features starting with `auth`
