# CLUBSO Student App — Comprehensive Audit Report

> **Audited Against**: `materials/documentation/specification (ET)/`
> **Scope**: All student-facing features (mobile app + shared auth). Admin portal excluded.
> **Date**: 2026-03-15
> **Overall Coverage**: ~70%

---

## Executive Summary

The codebase is substantially implemented with all core flows present. However, there are meaningful gaps in security, event handling, and analytics that should be addressed before final submission.

| Severity | Count |
|----------|-------|
| 🔴 Blocking / Critical | 5 |
| 🟡 Important | 7 |
| 🟠 Nice-to-Have | 8 |

---

## Coverage by Domain

| Domain | Fully ✅ | Partial ⚠️ | Missing ❌ | Broken 🔴 |
|--------|----------|------------|-----------|-----------|
| Auth & Profile | 12 | 5 | 2 | 1 |
| Club Management | 9 | 4 | 1 | 0 |
| Event Management | 8 | 3 | 3 | 1 |
| Social | 5 | 3 | 1 | 1 |
| Badges & Gamification | 3 | 3 | 1 | 1 |
| AI Assistant | 6 | 1 | 0 | 0 |
| Notifications | 5 | 2 | 0 | 1 |
| Analytics | 1 | 2 | 0 | 2 |

---

## 🔴 Blocking / Critical

### 1. No Admin Email Block at Registration

**Spec**: `user_management_spec.md §2.1 [C5]`
**File**: `lib/features/shared/auth/screens/registration_screen.dart`, `auth_repository.dart`

If a student attempts to register with an email belonging to an administrator account, the app must show *"This email is registered as an administrator."* and block the OTP. No such check exists — admins can self-register as students.

**Fix**: Before calling `signInWithOtp()`, query the admin accounts table and block with an error if the email matches.

---

### 2. No CAPTCHA — Account Enumeration Possible

**Spec**: `user_management_spec.md §2.1 [C3]`
**File**: All auth screens

The spec requires CAPTCHA to be passed before revealing account existence. No CAPTCHA integration exists. Account enumeration is trivially possible.

**Fix**: Integrate Google reCAPTCHA v3 (invisible) on the registration email step. Block OTP until CAPTCHA passes.

---

### 3. No Club Suspended Status Check on Apply

**Spec**: `club_management_spec.md`
**File**: `lib/features/mobile/club/screens/club_apply_screen.dart`, `club_repository.dart`

Users can submit applications to suspended or closed clubs. There is no pre-submit check on club status.

**Fix**: Add a `status` check in `ClubRepository.applyToClub()` and surface a blocking error if the club is not `active`.

---

### 4. No Event Dispute Flow

**Spec**: `event_management_spec.md §2.6`
**File**: `lib/features/mobile/event/screens/event_detail_screen.dart`

After a QR check-in is recorded, the student must be able to tap *"I didn't attend this"* to flag a dispute. No such UI exists anywhere in the event or check-in screens.

**Fix**: Add a dispute button on `event_detail_screen.dart` for events where the student is marked as attended. Wire it to a new report row in the database.

---

### 5. No Offline Check-In Support

**Spec**: `event_management_spec.md [E7]`
**File**: `lib/features/mobile/event/screens/event_detail_screen.dart`, `event_repository.dart`

Events held in low-connectivity venues will fail entirely — no local attendee list is cached and no sync-on-reconnect exists.

**Fix**: Pre-download the attendee list for registered events. Allow the scanner to operate offline against the local list and sync when connectivity is restored.

---

## 🟡 Important (Should Fix)

### 6. President/VP 2FA Not Enforced

**Spec**: `user_management_spec.md [C5, C15]`
**File**: `auth_repository.dart`, `club_repository.dart`

The 2FA flag is honored at login but never *required* at account creation or on leadership promotion. A president can exist with `is_2fa_enabled = false`.

**Fix**: In `acceptApplication()` / leadership transfer, auto-set `is_2fa_enabled = true` for president/VP roles and block any attempt to disable it for those roles.

---

### 7. Portfolio URL / Skill Tags Not Visible on Profile View

**Spec**: `user_management_spec.md`
**File**: `lib/features/mobile/profile/screens/profile_screen.dart`

Both fields exist on `edit_profile_screen.dart` and are used to pre-fill club applications, but are not displayed on the profile view screen. Users cannot see their own application profile at a glance.

**Fix**: Add a Portfolio / Skills section to `profile_screen.dart`.

---

### 8. No Re-Apply Button for Expired Applications

**Spec**: `club_management_spec.md`
**File**: `lib/features/mobile/club/screens/my_applications_screen.dart`

Applications with `status = expired` show no action. Users must go back to the club detail page to re-apply — there is no direct re-apply CTA.

**Fix**: Add a *Re-apply* button on expired application cards that routes to `club_apply_screen.dart` pre-populated with the same club.

---

### 9. No Rejection Reason View

**Spec**: `club_management_spec.md`
**File**: `lib/features/mobile/club/screens/my_applications_screen.dart`

When an application is rejected, the leader must supply a reason, but there is no UI for students to view it.

**Fix**: Add a *View Reason* button / modal for rejected applications that surfaces the `rejection_reason` field.

---

### 10. MomentBucket 2-Photo Limit Not Enforced in UI

**Spec**: `social_spec.md [S7]`
**File**: `lib/features/mobile/social/screens/moment_bucket_screen.dart`

The database may enforce this, but the upload button remains active even when the student has already uploaded 2 photos. Users get a backend error with no friendly message.

**Fix**: Count the current user's photo submissions before showing the upload button and disable / hide it when the limit is reached.

---

### 11. No University Announcements in Feed

**Spec**: `social_spec.md`
**File**: `lib/features/mobile/social/screens/feed_screen.dart`, `social_providers.dart`

The spec includes a university-level announcement source (not tied to any club). Only club posts are currently fetched. University-wide posts are never surfaced.

**Fix**: Add a `university_announcements` query to the feed repository and include those posts in the All tab feed.

---

### 12. Post Caption 255-Char Limit Not Enforced in UI

**Spec**: `social_spec.md`
**File**: `lib/features/mobile/social/screens/create_post_screen.dart`

The database column is `VARCHAR(255)` but there is no `maxLength` constraint or character counter in the text field. Users will receive a cryptic database error if they exceed the limit.

**Fix**: Add `maxLength: 255` and a live character counter to the caption `TextField`.

---

## 🟠 Nice-to-Have (Can Defer)

### 13. Badge Milestone Notifications Missing

**Spec**: `badges_spec.md [B4]`
**File**: `lib/features/mobile/badges/repositories/badge_repository.dart`

Spec requires push notifications at milestones (5, 10, 25, 50, 100) for stackable badges like Event Participant. Only first-earn notifications are currently sent.

---

### 14. Stackable Badge Count Not Tracked / Displayed

**Spec**: `badges_spec.md [B3–B4]`
**File**: Badge model, `lib/features/mobile/badges/screens/my_badges_screen.dart`

For repeatable badges (e.g. *Event Participant*), the spec requires a count to be displayed. The model and UI currently treat each badge as a single instance.

---

### 15. Per-Badge Showcase Toggle UI

**Spec**: `user_management_spec.md`
**File**: `lib/features/mobile/badges/screens/my_badges_screen.dart`

Users should be able to toggle individual badge visibility from the badges list. Currently, showcase management is only possible from the profile screen.

---

### 16. Early Bird Badge (First 10 Registrants) Not Implemented

**Spec**: `badges_spec.md`
**File**: `badge_repository.dart`, `event_repository.dart`

The Early Bird badge requires checking whether the student was among the first 10 to register for an event. No registration-rank tracking exists.

---

### 17. Club Health Score Not Displayed to Leaders

**Spec**: `analytics_spec.md`
**File**: `lib/features/mobile/club/screens/club_detail_screen.dart`

Leaders should see their club's health score (Healthy / At Risk / Ghost) and the breakdown. This is only surfaced in the admin portal.

---

### 18. Health Score Algorithm Mismatch (On-Device Engine)

**Spec**: `analytics_spec.md §2.2`
**File**: `lib/edge/health_score/health_score.dart`

The on-device `HealthScoreEngine` uses different weights and tier names than the spec:

| Pillar | Spec | Code |
|--------|------|------|
| Events | **40%** | 30% (Recency) |
| Active members | **40%** | 40% (Engagement) |
| Posts | **20%** | 30% (Consistency) |

Status tiers are also renamed: spec uses Healthy / At Risk / Ghost; code uses Elite / Active / Stagnant / At Risk.

**Fix**: Rewrite `HealthScoreEngine.calculate()` to use the 40/40/20 spec weights and rename tiers.

---

### 19. AI Response Timeout Not Enforced

**Spec**: `ai_assistant_spec.md [AI7]`
**File**: `lib/features/mobile/ai_assistant/providers/chat_provider.dart`

The spec requires responses in < 3 seconds. No timeout or SLA guard is implemented — a slow Gemini response will hang indefinitely.

---

### 20. Max Messages Warning Before 50-Message Cap

**Spec**: `ai_assistant_spec.md`
**File**: `lib/features/mobile/ai_assistant/providers/chat_provider.dart`

The cap is enforced, but users receive no warning as they approach it (e.g., at 45 messages). The session abruptly ends.

---

## ✅ Fully Working Features

The following are confirmed implemented and spec-compliant:

**Auth & Profile**
- Registration wizard (7 steps: email → OTP → name → password → university detection → academic info → interests)
- Login with email + password
- 5-attempt lockout (5-minute cooldown)
- Forgot password (deep link via Supabase)
- Deactivated account check
- Digital ID QR (static, `clubso://student/{id}`, auto-brightness boost)
- Change password (8+ chars, 1 uppercase, 1 number)
- 2FA toggle flow (OTP verification on enable/disable)
- Edit profile (all editable fields, immutable name/faculty/program enforced)
- View other profiles (`public_profile_screen.dart` with profileId param)
- Notification preferences (6 categories, emergency lock)
- Showcase badges (max 3, displayed on profile)

**Club Management**
- Club discovery (horizontal card scroll on Discover)
- Club detail (banner, description, member count, events, posts tab)
- Apply to club (motivation + contribution required, moderation on reason text, 3-club limit check, pending-app check)
- My applications list (all statuses: pending, approved_pending_student, accepted, rejected, expired)
- Respond to approval (accept/decline flow)
- Leave club (president gate: must transfer first)
- My clubs list with role badges
- Leader: view + approve/reject applications (rejection requires reason)
- Leader: member list with promote/demote/remove
- Leadership transfer (2FA-gated)
- Club documents (upload/download/delete, 10 MB limit)

**Event Management**
- Event discovery (Discover tab with category/date/status filters)
- Event detail (banner, description, venue, capacity, spots remaining)
- Register for event (capacity check, waitlist, conflict warning via ScheduleEngine)
- Time-conflict warning (non-blocking)
- QR check-in scanner (30-minute buffer, `clubso://student/` prefix validation)
- Volunteer presence marking (committee+ can mark)
- Event delay screen (reason required)
- Event cancel screen (reason required)
- Full event status lifecycle (draft → pending → approved → published → completed/cancelled)

**Social**
- Home feed (All tab + per-joined-club filter tabs)
- Post types (announcement, update, gallery, poll)
- Visibility toggle (public / members-only)
- Post pinning with duration selector
- Comment on posts (with on-device text moderation)
- Content reporting (5 reason categories + optional details)
- MomentBucket view and photo upload

**Badges & AI**
- My badges grid (all earned badges with detail on tap)
- Full badge awarding engine (check-in, volunteer mark, club join, committee promotion triggers)
- AI assistant chat (Gemini-backed, local-only SharedPreferences storage, session-based deletion)
- Quick action chips, typing indicator, club recommendation cards
- University-scoped RAG context, anonymized for privacy

**Notifications**
- All 9 trigger types implemented (event reminders, cancelled, delayed, application status, waitlist, badge earned, announcement, emergency)
- Emergency alert cannot be disabled; full-screen modal on app open
- Notification centre (unread badge, mark as read, tap-to-navigate)

---

## Recommended Fix Order

| Priority | Issue | File(s) |
|----------|-------|---------|
| 1 | Admin email detection at registration | `registration_screen.dart`, `auth_repository.dart` |
| 2 | Club suspended check on apply | `club_apply_screen.dart`, `club_repository.dart` |
| 3 | Rejection reason view + re-apply button | `my_applications_screen.dart` |
| 4 | President/VP 2FA enforcement on promotion | `club_repository.dart` |
| 5 | Event dispute flow UI | `event_detail_screen.dart` |
| 6 | University posts in feed | `feed_screen.dart`, `social_repository.dart` |
| 7 | Post 255-char limit + counter | `create_post_screen.dart` |
| 8 | MomentBucket photo limit UI | `moment_bucket_screen.dart` |
| 9 | Health score algorithm fix (40/40/20 + tier names) | `lib/edge/health_score/health_score.dart` |
| 10 | Badge milestone notifications + stackable count | `badge_repository.dart`, badge model |
