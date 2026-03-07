# CLUBSO Foundation Handover

> **Date**: 2026-01-30  
> **For**: CY (Admin Dashboard Developer)  
> **From**: ET (Mobile Developer)

---

## Quick Start

```bash
# 1. Clone the repo
git clone <repo-url>
cd fnypj_clubso

# 2. Install dependencies
flutter pub get

# 3. Run the app
flutter run
```

---

## Project Structure

```
lib/
├── main.dart                    # Entry point (Supabase init + Riverpod)
├── app.dart                     # Root widget (MaterialApp.router)
├── core/                        # Shared infrastructure
│   ├── constants/               # App & Supabase constants
│   ├── errors/                  # Custom exceptions
│   ├── router/                  # GoRouter config
│   ├── services/                # Supabase service
│   └── theme/                   # Colors, typography, themes
├── features/
│   ├── mobile/                  # ET's work area (DO NOT MODIFY)
│   ├── admin/                   # YOUR work area
│   └── shared/                  # Shared between mobile/admin
│       └── auth/                # Auth repository & providers
└── shared/                      # Shared models, enums, utils
```

---

## Key Files to Know

| File | Purpose |
|------|---------|
| `lib/core/constants/supabase_constants.dart` | Table names (use `Tables.club` not `'club'`) |
| `lib/core/theme/app_colors.dart` | Color palette (NEVER use #FFFFFF or #000000!) |
| `lib/core/router/app_router.dart` | Add your admin routes here |
| `lib/features/shared/auth/` | Shared auth logic |

---

## Database (28 Tables)

| Domain | Tables |
|--------|--------|
| **Core** | `universities`, `profile`, `student`, `system_settings` |
| **Club** | `club`, `club_memberships`, `club_application`, `club_documents`, `leadership_transfer`, `club_categories` |
| **Event** | `event`, `event_registrations`, `venues`, `event_categories`, `venue_types` |
| **Social** | `posts`, `post_comments`, `moment_bucket`, `moment_photos`, `post_types` |
| **Badges** | `badges`, `badge_types`, `earned_badges` |
| **Admin** | `notification`, `notification_recipient`, `reports`, `activity_logs`, `document_types` |

> ⚠️ **RLS is DISABLED** for development. See `materials/documentation/rls_configuration.md`.

---

## Color Rules

| Do | Don't |
|----|-------|
| `AppColors.white` (#F8F9FA) | `Colors.white` or #FFFFFF |
| `AppColors.black` (#2D3436) | `Colors.black` or #000000 |
| `AppColors.brand` (#8AB8A0) | Random greens |
| `AppColors.danger` (#E74C3C) | Random reds |

Full guidelines: `materials/documentation/color_guidelines.md`

---

## Your Admin Routes (Already Scaffolded)

Edit `lib/core/router/app_router.dart` - admin routes are at line ~140:

```dart
GoRoute(
  path: RoutePaths.adminDashboard,  // '/admin'
  name: RouteNames.adminDashboard,
  builder: (context, state) => const AdminDashboardScreen(), // Replace placeholder
  routes: [
    // Add your subroutes here
  ],
),
```

---

## Supabase Access

```dart
import 'package:fnypj_clubso/core/services/services.dart';
import 'package:fnypj_clubso/core/constants/constants.dart';

// Query example
final clubs = await SupabaseService.from(Tables.club).select();

// Auth example
final user = SupabaseService.auth.currentUser;
```

---

## Questions?

Contact ET or check `materials/documentation/` for more details.
