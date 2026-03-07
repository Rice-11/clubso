# Account Management — Full Implementation Plan

## Status Assessment

### Already Implemented (SKIP)
- ✅ 2.1 Registration (7-step wizard, DB domain validation, OTP)
- ✅ 2.2 Login (email/password, admin blocking, incomplete registration check)
- ✅ 2.3 Logout (confirmation dialog in settings)
- ✅ 2.4 Forgot Password (deep link, C7 compliant)
- ✅ 2.5 View Profile (academic info, interests, application profile)
- ✅ 2.6 Edit Profile (avatar, year/semester/interests/skills/portfolio)
- ✅ 2.8 Change Password (new + confirm, complexity check)
- ✅ 2.10 Deactivate Account (management-only, no mobile code needed)

### Needs Implementation (6 features — ALL COMPLETE)

---

## Feature 1: Login Lockout [C6]

**Spec**: 5 failed attempts → 5-minute cooldown

**Approach**: Client-side tracking via `SharedPreferences` (already in pubspec). Supabase also rate-limits server-side, so this is an additional UX layer.

**Files to modify:**
- `lib/features/shared/auth/providers/login_controller.dart`
  - Add `_checkLockout()` method — reads `login_failed_count` + `login_lockout_until` from SharedPreferences
  - In `signIn()`: check lockout before attempting auth. On failure increment counter. At 5 → set lockout expiry. On success → reset.
  - Add `LoginState.lockoutRemainingSeconds` field (nullable int) for countdown display
  - Add periodic timer for countdown UI updates during lockout
  - Use `AppConstants.maxLoginAttempts` (5) and `AppConstants.loginLockoutMinutes` (5)

---

## Feature 2: Digital ID Screen [C10-C12]

**Spec**: QR code = `clubso://student/{student_id}`, static, auto-brightness

**New packages**: `qr_flutter`, `screen_brightness`

**Files to create:**
- `lib/features/mobile/profile/screens/digital_id_screen.dart`
  - Reads from `profileProvider` to get `studentId`, `fullName`, `universityName`
  - QR code generated from `clubso://student/{studentId}` [C11]
  - University name + student name above QR
  - Student ID number below QR
  - `initState()`: save current brightness, set to max [C12]
  - `dispose()`: restore original brightness [C12]

**Files to modify:**
- `lib/features/mobile/profile/screens/screens.dart` — add export
- `lib/core/router/app_router.dart` — replace placeholder route with real screen
- `pubspec.yaml` — add `qr_flutter` and `screen_brightness` packages

---

## Feature 3: 2FA System [C5, C15-C16]

**Spec**: Email OTP as 2FA after password auth. Mandatory for admins/presidents/VPs.

**Approach**: Store `is_2fa_enabled` in `user.userMetadata`. During login, after password auth succeeds, check the flag + club membership roles. If 2FA needed: sign out, send OTP, navigate to 2FA screen. On OTP verify, session re-created.

**Files to modify:**
- `lib/features/shared/auth/providers/login_controller.dart`
  - `LoginState`: add `requires2FA` (bool), `twoFAEmail` (String?) fields
  - `signIn()`: after password auth, check 2FA. If needed: sign out, send OTP via `signInWithOtp()`, set state with `requires2FA: true` + `twoFAEmail`. Return false (login screen handles navigation).
  - `verify2FA(String code)`: verifies OTP via `verifyOtp()`, resets state, returns true on success
  - `_check2FARequired(User user)`: checks `user.userMetadata['is_2fa_enabled']` AND queries `club_memberships` for president/VP role

- `lib/features/shared/auth/screens/login_screen.dart`
  - Add `ref.listen` to detect `requires2FA == true` → navigate to 2FA OTP screen

**Files to create:**
- `lib/features/shared/auth/screens/two_fa_screen.dart`
  - 6-digit OTP input field
  - Verify button
  - Resend timer (60s cooldown)
  - Uses `loginControllerProvider.notifier.verify2FA(code)`
  - On success → navigate to home

**Files to modify for settings:**
- `lib/features/mobile/profile/screens/settings_screen.dart`
  - Replace disabled 2FA placeholder with working toggle
  - Read `is_2fa_enabled` from `SupabaseService.currentUser?.userMetadata`
  - Check mandatory roles (president/VP) → lock toggle ON if applicable
  - Toggle flow: send OTP → verify → update user metadata

- `lib/features/shared/auth/screens/screens.dart` — add `two_fa_screen.dart` export
- `lib/core/router/route_names.dart` — add `twoFA` route name
- `lib/core/router/app_router.dart` — add `/two-fa` route

---

## Feature 4: Notification Preferences [C19-C21]

**Spec**: Toggle switches per category. Emergency alerts locked ON. Immediate save.

**Approach**: Store as JSON object in `user.userMetadata['notification_preferences']`.

Default: `{ event_reminders: true, club_announcements: true, application_updates: true, waitlist_promotions: true, badge_earned: true, emergency_alerts: true }`

**Files to create:**
- `lib/features/mobile/profile/screens/notification_preferences_screen.dart`
  - `ConsumerStatefulWidget` with `SwitchListTile` for each category
  - Emergency Alerts tile is always ON with locked icon, `onChanged: null`
  - Each toggle: call `AuthRepository.updateUser(data: { 'notification_preferences': {...} })` immediately [C21]
  - No save button needed
  - Read initial values from `SupabaseService.currentUser?.userMetadata['notification_preferences']`

**Files to modify:**
- `lib/features/mobile/profile/screens/screens.dart` — add export
- `lib/features/mobile/profile/screens/settings_screen.dart` — enable the Notification Preferences tile, wire to new route
- `lib/core/router/route_names.dart` — add `notificationPreferences` route
- `lib/core/router/app_router.dart` — add route under profile/settings

---

## ✅ Feature 5: Badge Management [C22-C24]

**Spec**: Grid of earned badges, showcase selector (max 3), visibility toggle.

**DB Migration needed:**
- Add `is_visible BOOLEAN DEFAULT true` to `earned_badges`
- Add `is_showcased BOOLEAN DEFAULT false` to `earned_badges`

**Files to create:**
- `lib/features/mobile/badges/models/badge_model.dart`
  - `BadgeModel`: id, name, description, iconUrl, category, isStackable, rarity, createdAt
  - `EarnedBadgeModel`: id, studentId, badgeId, badge (BadgeModel), count, earnedAt, isVisible, isShowcased

- `lib/features/mobile/badges/repositories/badge_repository.dart`
  - `getEarnedBadges(String studentId)` — join `earned_badges` + `badges`
  - `toggleShowcase(String earnedBadgeId, bool isShowcased)` — update with max 3 validation
  - `toggleVisibility(String earnedBadgeId, bool isVisible)` — update

- `lib/features/mobile/badges/providers/badge_provider.dart`
  - `BadgeNotifier extends AsyncNotifier<List<EarnedBadgeModel>>` — loads current user's badges
  - Methods: `toggleShowcase()`, `toggleVisibility()`, `refresh()`
  - `showcaseBadgesProvider` — derived provider filtering `isShowcased == true`

- `lib/features/mobile/badges/screens/my_badges_screen.dart`
  - Showcase section at top (up to 3 highlighted badges)
  - Grid of all badges below
  - Tap badge → bottom sheet with details
  - Long press or detail sheet → toggle showcase/visibility

- `lib/features/mobile/badges/widgets/badge_card.dart`
  - Badge icon/emoji, name, rarity indicator
  - Showcase star icon, visibility indicator

- `lib/features/mobile/badges/widgets/badge_detail_sheet.dart`
  - Full badge info: name, description, category, rarity, earned date, count
  - Toggle buttons: "Show on Profile", "Showcase" (if < 3 or already showcased)

**Files to modify:**
- Barrel exports: `models/models.dart`, `repositories/repositories.dart`, `providers/providers.dart`, `screens/screens.dart`, `widgets/widgets.dart`
- `lib/core/router/app_router.dart` — replace myBadges placeholder with real screen
- `lib/core/constants/supabase_constants.dart` — add `Tables.badges` and `Tables.earnedBadges` if not present

---

## ✅ Feature 6: View Other Profiles [2.12]

**Spec**: Public view with limited fields. No email/portfolio. Navigation depth limit.

**Files to create:**
- `lib/features/mobile/profile/screens/public_profile_screen.dart`
  - Takes `studentId` parameter
  - Shows: Name, Avatar, Faculty, Programme, Interests, Showcase Badges, Clubs joined, Events attended
  - Hides: Email, Portfolio URL, Skill Tags (private per spec)
  - Club/Event taps navigate to detail without participant lists

- `lib/features/mobile/profile/repositories/profile_repository.dart` (modify)
  - Add `getPublicProfile(String studentId)` — fetches limited fields

**Files to modify:**
- `lib/features/mobile/profile/screens/screens.dart` — add export
- `lib/core/router/route_names.dart` — add `publicProfile` route
- `lib/core/router/app_router.dart` — add `/student/:id` route

---

## Implementation Order

1. **Packages & Migration** — add packages to pubspec, run DB migration
2. **Login Lockout** [C6] — self-contained, modifies 1 file
3. **Digital ID** [C10-C12] — self-contained, 1 new screen
4. **Notification Preferences** [C19-C21] — 1 new screen + settings wiring
5. **2FA System** [C5, C15-C16] — most complex, touches login + settings + new screen
6. **Badge Management** [C22-C24] — new feature domain, multiple files
7. **View Other Profiles** [2.12] — depends on badge provider for showcase display

## Notes
- All providers use Riverpod 3.x patterns: `Notifier<T>` with `NotifierProvider`, NOT `StateNotifier`
- autoDispose: `NotifierProvider.autoDispose<T, S>` where T extends `Notifier<S>`
- AsyncValue: `.asData?.value` NOT `.valueOrNull`
- Table access: `SupabaseService.from(Tables.tableName)` — never hardcode strings
