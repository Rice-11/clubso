# Platform Security

> **Web = Admin only** | **Mobile = Students only**

---

## How It Works

The router uses `kIsWeb` (a compile-time constant) to enforce:

| Platform | Tries to access | Result |
|----------|-----------------|--------|
| Web | `/login`, `/home`, etc. | ❌ Redirects to `/admin` |
| Web | `/admin/*` | ✅ Allowed |
| Mobile | `/admin/*` | ❌ Redirects to `/home` |
| Mobile | `/login`, `/home`, etc. | ✅ Allowed |

---

## Why This Is Secure

- `kIsWeb` is determined at **compile time**, not by the URL
- Users **cannot fake** their platform
- URL manipulation on web still triggers the redirect

---

## Code Location

See `lib/core/router/app_router.dart` lines 23-48.

```dart
redirect: (context, state) {
  final path = state.matchedLocation;
  final isAdminRoute = path.startsWith('/admin');
  
  // WEB: Force all routes to /admin/*
  if (kIsWeb && !isAdminRoute) {
    return RoutePaths.adminDashboard;
  }
  
  // MOBILE: Block /admin/* routes
  if (!kIsWeb && isAdminRoute) {
    return RoutePaths.home;
  }
  
  return null;
},
```
