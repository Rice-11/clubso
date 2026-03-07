# PROJECT HANDOVER SUMMARY & CONTEXT

> **Date**: 2026-01-26
> **Project**: CLUBSO (University Co-curricular Club Management System)
> **Status**: ⚠️ **CRITICAL - RECONSTRUCTION REQUIRED**

## 🛑 TO THE NEXT AI ASSISTANT: READ THIS FIRST

You are likely accessing this project to find that the `lib/` directory is **almost empty**.
- **Present**: `lib/main.dart`, `lib/app.dart`, `pubspec.yaml`.
- **MISSING**: `models/`, `screens/`, `providers/`, `repositories/`, `widgets/`.

**Do not panic. This is a known state.** The source code files were lost/not committed, but the **Implementation Blueprints are complete.**

---

## 🏗️ RECONSTRUCTION INSTRUCTIONS

Your primary task will likely be to **reconstruct the application** using the detailed documentation available in this repository.

### 1. The Source of Truth
**You MUST read these files before writing any code:**

1.  **`materials/documentation/class_specifications.md`**
    *   This is the **Holy Grail**. It contains the EXACT definition of every class, model, and generated file you need to recreate.
    *   It defines 30+ classes across 7 domains (Core, Club, Event, Social, etc.).
    *   It defines all Enums and relationship logic.

2.  **`materials/documentation/CONVERSATION_CONTEXT.md`**
    *   High-level overview of the system architecture, modules, and business rules.
    *   Explains the "Why" behind the design decisions (e.g., why specialized lookup tables are used).

3.  **`lib/app.dart`**
    *   This file is **intact**. Read it to understand the `AuthWrapper` logic, the theme configuration, and the expected imports (which will guide what files you need to create first).

### 2. Recommended Order of Reconstruction
To get the app compiling again, follow this order:

1.  **Models & Enums** (`lib/models/`)
    *   Recreate all classes defined in `class_specifications.md`.
    *   *Tip*: Use `listing_by_domain` to organize them (e.g., `lib/models/club/club.dart`).

2.  **Repositories** (`lib/repositories/`)
    *   Create the Supabase service classes.

3.  **Providers** (`lib/providers/`)
    *   Re-implement the Riverpod providers referenced in `app.dart` (`auth_provider`, `pending2FAProvider`, etc.).

4.  **Screens** (`lib/screens/`)
    *   Start with `screens/auth/login_screen.dart` and `screens/home/home_screen.dart` as they are entry points.

---

## 🛠️ TECH STACK DETAILS

-   **Framework**: Flutter (Dart)
-   **State Management**: Riverpod (HookConsumerWidget, ConsumerStatefulWidget)
-   **Backend**: Supabase (PostgreSQL, Auth)
-   **Architecture**:
    -   **Feature-first/Domain-driven** folder structure is preferred.
    -   **Row Level Security (RLS)** is critical for the backend logic.

## ⚠️ KEY "GOTCHAS" / CONTEXT
-   **Admin Handling**: There is no admin app in this codebase. Admins are blocked from the mobile app (see `_check2FAOnSignIn` in `app.dart`).
-   **2FA Logic**: It's complex. Presidents are forced to have 2FA. The logic resides partly in `app.dart` and partly in `AuthWrapper`.
-   **Database**: The database schema is assumed to be deployed on Supabase.

*Good luck. The blueprint is solid; you just need to lay the bricks.*
