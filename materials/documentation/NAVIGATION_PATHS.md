# CLUBSO — All Navigation Paths by User Type

> **Convention**: Starting point = Home (Feed tab, post-login) for mobile · Admin Dashboard for web · Login screen for auth flows. Each screen transition = 1 step.
> **Date**: 2026-03-14

---

## 🔐 Auth / Onboarding (Unauthenticated)

*Starting from: Login screen (forced redirect on app open)*

| Steps | Path | Goal |
|-------|------|------|
| **8** | Login → **Register** → Email (1) → OTP verify (2) → Full name (3) → Password (4) → University detect (5) → Academic info (6) → Interests (7) → Home | New account registration |
| **2** | Login → enter creds → **2FA OTP screen** → enter code → Home | Login with 2FA enabled |
| **1** | Login → **Forgot Password screen** | Reset password |
| **1** | Login → enter creds → Home | Standard login |

---

## 👤 Student (any authenticated mobile user)

*Starting from: Feed tab (home)*

| Steps | Path | Goal |
|-------|------|------|
| **6** | Feed → Discover → **Search** → Club Detail → Club Events → Event Detail → **Check-in Scanner** | QR check-in (via search) |
| **6** | Feed → Discover → **Search** → Club Detail → Club Events → Event Detail → **MomentBucket** | Upload moment photo (via search) |
| **5** | Feed → Discover → Club Detail → Club Events → Event Detail → **Check-in Scanner** | QR check-in (via browse) |
| **5** | Feed → Discover → Club Detail → Club Events → Event Detail → **MomentBucket** | Upload moment photo (via browse) |
| **4** | Feed → Discover → **Search** → Club Detail → **Apply Screen** | Apply to join a club (via search) |
| **4** | Feed → Discover → Club Detail → Club Events → **Event Detail** | View event detail + register (browse) |
| **4** | Feed → Discover → Club Detail → **Members** → **Public Profile** | View a club member's profile |
| **3** | Feed → Discover → Club Detail → **Apply Screen** | Apply to join a club (browse) |
| **3** | Feed → Discover → Club Detail → **Members** | View club member list |
| **3** | Feed → Discover → Club Detail → **Documents** | View club constitution/files |
| **3** | Feed → Profile → **My Clubs** → Club Detail | Navigate to a club I'm in |
| **3** | Feed → Profile → **Settings** → Change Password | Change password |
| **3** | Feed → Profile → **My Events** → Event Detail | View a registered event |
| **2** | Feed → Notification Center → tap notif → **Event/Post/Club** | Deep-link from notification |
| **2** | Feed → Discover → **AI Assistant** | Open AI chat assistant |
| **2** | Feed → Profile → **My Clubs** | View my club memberships |
| **2** | Feed → Profile → **My Applications** | View my pending applications |
| **2** | Feed → Profile → **My Events** | View events I registered for |
| **2** | Feed → Profile → **Digital ID** | Show QR identity card |
| **2** | Feed → Profile → **My Badges** | View earned badges |
| **2** | Feed → Profile → **Participation Summary** | View co-curricular portfolio |
| **2** | Feed → Profile → **Edit Profile** | Update name/bio/avatar/interests |
| **2** | Feed → Profile → **Settings** | Open settings |
| **2** | Feed → Profile → **Notification Preferences** | Manage notification types |
| **2** | Feed → **Post Detail** → tap commenter → **Public Profile** | View another user's profile |
| **1** | Feed → **Notification Center** | View all notifications |
| **1** | Feed → tap post card → **Post Detail** + comments | Read a post and its comments |

---

## 🏛️ Club Leader (President / VP / Secretary / Treasurer / Committee)

*All student paths apply + the following. Starting from: Feed tab*

| Steps | Path | Goal |
|-------|------|------|
| **7** | Feed → Profile → My Clubs → Club Detail → Club Dashboard → Club Events → Event Detail → **Presence Marking** | Mark volunteer attendance (Profile path) |
| **7** | Feed → Profile → My Clubs → Club Detail → Club Dashboard → Club Events → Event Detail → **Event Delay** | Delay an event (Profile path) |
| **7** | Feed → Profile → My Clubs → Club Detail → Club Dashboard → Club Events → Event Detail → **Event Cancel** | Cancel an event (Profile path) |
| **7** | Feed → Profile → My Clubs → Club Detail → Club Dashboard → Club Events → Event Detail → **Event Registrations** | View event attendee list (Profile path) |
| **6** | Feed → Profile → My Clubs → Club Detail → Club Dashboard → Club Events → **Create Event** | Create a new event (Profile path) |
| **6** | Feed → Discover → Club Detail → Club Dashboard → Club Events → Event Detail → **Presence Marking** | Mark volunteer attendance (Discover path) |
| **6** | Feed → Discover → Club Detail → Club Dashboard → Club Events → Event Detail → **Event Delay** | Delay an event (Discover path) |
| **6** | Feed → Discover → Club Detail → Club Dashboard → Club Events → Event Detail → **Event Cancel** | Cancel an event (Discover path) |
| **6** | Feed → Discover → Club Detail → Club Dashboard → Club Events → Event Detail → **Event Registrations** | View event attendee list (Discover path) |
| **5** | Feed → Profile → My Clubs → Club Detail → Club Dashboard → **Leader Applications** | Review member join applications (Profile path) |
| **5** | Feed → Profile → My Clubs → Club Detail → Club Dashboard → **Comment Moderation** | Moderate flagged comments (Profile path) |
| **5** | Feed → Discover → Club Detail → Club Dashboard → Club Events → **Create Event** | Create a new event (Discover path) |
| **5** | Feed → Discover → Club Detail → Club Events → Event Detail → **Check-in Scanner** | Run QR check-in as organiser |
| **4** | Feed → Profile → My Clubs → Club Detail → **Club Dashboard** | Open club management dashboard |
| **4** | Feed → Profile → My Clubs → Club Detail → **Create Post** | Create a social post (Profile path) |
| **4** | Feed → Profile → My Clubs → Club Detail → **Club Documents** | Manage/upload documents (Profile path) |
| **4** | Feed → Discover → Club Detail → Club Dashboard → **Leader Applications** | Review applications (Discover path) |
| **4** | Feed → Discover → Club Detail → Club Dashboard → **Comment Moderation** | Moderate comments (Discover path) |
| **3** | Feed → Discover → Club Detail → **Club Dashboard** | Open club dashboard (Discover path) |
| **3** | Feed → Discover → Club Detail → **Create Post** | Create a post (Discover path) |
| **3** | Feed → Discover → Club Detail → **Club Documents** | Manage documents (Discover path) |

---

## 👑 Club President Only

*Exclusive paths requiring President role. Starting from: Feed tab*

| Steps | Path | Goal |
|-------|------|------|
| **6** | Feed → Profile → My Clubs → Club Detail → Club Dashboard → **Leadership Transfer** → 2FA OTP Screen | Initiate leadership handover (Profile path) |
| **5** | Feed → Discover → Club Detail → Club Dashboard → **Leadership Transfer** → 2FA OTP Screen | Initiate leadership handover (Discover path) |

---

## ⚙️ Admin (Web only)

*Starting from: Admin Dashboard (web landing screen after login)*

| Steps | Path | Goal |
|-------|------|------|
| **3** | Dashboard → Event Queue tab → tap event → **Approve/Reject** | Moderate a pending event |
| **3** | Dashboard → Club Registry tab → tap application → **Approve/Reject** | Approve a club registration |
| **3** | Dashboard → Safety Center tab → tap report → **Action** (remove/dismiss) | Action a flagged content report |
| **2** | Dashboard → Club Registry tab → **Pending/Active/Suspended tabs** | Browse club registrations |
| **2** | Dashboard → Event Queue tab → **Event list** | View pending events |
| **2** | Dashboard → Safety Center tab → **Reports list** | View flagged content |
| **1** | Dashboard → **Club Health tab** | View all clubs' health scores |
| **1** | Dashboard → **Audit Logs tab** | View system audit trail |
| **1** | Dashboard → **Moderator Test tab** (dev) | Test content moderation engine |
| **0** | — Dashboard Overview (landing) — | View system metrics at a glance |

---

## Summary — Path Depth by User

| Longest Path | User Type | Steps |
|---|---|---|
| Register new account | New user | 8 |
| Mark volunteer presence / Delay / Cancel / View registrations (Profile path) | Club Leader | 7 |
| Same actions via Discover · Create event (Profile path) | Club Leader | 6 |
| Leadership Transfer (Profile path) | President | 6 |
| QR check-in via search | Student | 6 |
| Leadership Transfer (Discover path) | President | 5 |
| Create event (Discover path) · Review applications (Profile path) | Club Leader | 5 |
| QR check-in via browse | Student | 5 |
| Review applications (Discover path) · Create post (Profile path) | Club Leader | 4 |
| Apply to club via search · View event detail | Student | 4 |
| Approve/action items | Admin | 3 |
| Apply to club (browse) · Change password | Student | 3 |
| View club dashboard (Discover path) | Leader | 3 |
| Tab switches + 1 destination | All | 2 |
| View notifications · Read a post | Student | 1 |
| Admin Dashboard overview | Admin | 0 |
