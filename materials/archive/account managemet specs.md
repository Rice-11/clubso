# User Management Specification (Revised)

> **Module**: Core Domain - User Management  
> **Status**: Draft v2.0 - Updated per User Feedback  
> **Last Updated**: 2026-01-28

---

## 1. Overview

User Management encompasses registration, authentication, profile management, and identity features.

### Entities Involved
| Entity | Role |
|--------|------|
| **University** | Validates email domain; must be registered in system |
| **Profile** | Auth identity (linked to Supabase Auth) |
| **Student** | Academic/co-curricular data extension of Profile |

---

## 2. Functionalities

### 2.1 Registration (Progressive Sign Up)

> **Design Decision**: Registration is a **multi-step wizard** to avoid overwhelming users.

#### Step-by-Step Flow

| Step | Screen | Fields | Validation |
|------|--------|--------|------------|
| 1 | Email | University Email | Check against `universities` table for valid domain |
| 2 | Verify Email | 8-digit OTP | Supabase sends OTP; user must enter to proceed |
| 3 | Real Name | First Name, Last Name | Required fields |
| 4 | Academic Info | Faculty, Programme, Year, Semester | Dropdowns |
| 5 | Password | Password, Confirm Password | Complexity check |
| 6 | Interests | Interest Chip Selector | Optional (can skip) |
| 7 | Complete | Success Screen | Redirect to Home |

#### Step 1: Email Validation

| Action | System Response |
|--------|-----------------|
| User enters email | System checks `universities.emailDomain` |
| Domain found | Proceed to OTP step |
| Domain NOT found | "This university has not registered with CLUBSO." |
| Email already in use | **Do NOT reveal** - proceed silently to OTP (see Security below) |
| **Email is Admin account** | "This email is registered as an administrator. Please use the Admin Portal to access your account." |

#### Step 2: Email Verification (OTP)

| Item | Description |
|------|-------------|
| **OTP Format** | 8-digit numeric code |
| **Validity** | 5 minutes |
| **Purpose** | Confirm email ownership before creating account |

> **Security Note**: If the email is already registered:
> - System sends OTP anyway (to prevent enumeration attack)
> - After OTP entry + CAPTCHA, inform user: "An account with this email already exists. Please contact your faculty if you believe this is an error."

#### Success Conditions
- Email domain matches registered university.
- OTP is correct and not expired.
- All required fields filled.
- Password meets complexity (min 8 chars, 1 uppercase, 1 number).
- *(Nice-to-have)* CAPTCHA passed.

#### Failure Conditions
| Condition | Message |
|-----------|---------|
| University not registered | "This university has not registered with CLUBSO." |
| OTP incorrect | "Invalid verification code." |
| OTP expired | "Verification code expired. Request a new one." |
| Password too weak | "Password must be at least 8 characters with 1 uppercase and 1 number." |
| Passwords don't match | "Passwords do not match." |
| Account exists (after CAPTCHA) | "An account with this email already exists. Contact faculty for assistance." |
| Admin email detected | "This email is registered as an administrator. Please use the Admin Portal." |

#### Business Rules
- `[C1]` Only registered university domains allowed (checked against `universities` table).
- `[C2]` Email verification via OTP required before account creation.
- `[C3]` *(Nice-to-have)* Do NOT reveal account existence until CAPTCHA is passed.
- `[C4]` Student record created with academic data from Step 4.
- `[C5]` **Admin emails are blocked** from mobile app registration - redirect to Admin Portal.

---

### 2.2 Login

| Item | Description |
|------|-------------|
| **Trigger** | User taps "Login" button |
| **UI Elements** | Email Input, Password Input, "Forgot Password" Link, "Login" Button |

#### Flow with 2FA Check

```
1. User enters email + password
2. Taps "Login"
3. Supabase authenticates credentials
   └─ If invalid → Error message
4. System checks if user has 2FA enabled (stored in profile/settings)
   └─ If 2FA OFF → Proceed to Home
   └─ If 2FA ON → Continue to Step 5
5. System sends OTP to user's email
6. User enters OTP
7. System verifies OTP
   └─ If valid → Proceed to Home
   └─ If invalid → Error message
```

#### 2FA Implementation (Supabase Workaround)

> **Technical Note**: Supabase does not have native TOTP 2FA. We implement Email OTP as 2FA.

| Component | Implementation |
|-----------|---------------|
| 2FA Flag | `profile.is2FAEnabled: Boolean` (or separate settings table) |
| OTP Trigger | After successful password auth, if flag is true, call `supabase.auth.signInWithOtp()` |
| OTP Verification | User enters code; system verifies via Supabase |

#### Who MUST have 2FA?
| Role | 2FA Requirement |
|------|------------------|
| Admin | **Mandatory** (cannot disable) |
| Club President | **Mandatory** (cannot disable) |
| **Vice President** | **Mandatory** (cannot disable) |
| Club Committee | Optional |
| Regular Student | Optional |

#### Success Conditions
- Credentials valid.
- Profile `isActive == true`.
- If 2FA enabled: OTP verified.

#### Failure Conditions
| Condition | Message |
|-----------|---------|
| Invalid credentials | "Invalid email or password." |
| Account deactivated | "Your account has been deactivated. Contact support." |
| OTP incorrect | "Invalid verification code." |
| Too many attempts | "Too many failed attempts. Try again in 5 minutes." |

#### Business Rules
- `[C5]` Admins and Club Presidents **must** have 2FA (auto-enabled, cannot disable).
- `[C6]` 5 failed login attempts = 5-minute lockout.

---

### 2.3 Logout

| Item | Description |
|------|-------------|
| **Trigger** | User taps "Logout" in Settings |
| **Flow** | Confirmation → Supabase session cleared → Redirect to Login |

No failure conditions (local session always cleared).

---

### 2.4 Forgot Password

| Item | Description |
|------|-------------|
| **Trigger** | User taps "Forgot Password" on Login Screen |
| **Flow** | Enter email → Supabase sends deep link → User clicks link → Password reset form |

> **Note**: Uses Supabase Deep Linking. Visual flow is functional but may feel "wonky" (redirect flow).

#### Business Rules
- `[C7]` Do NOT reveal if email exists: "If this email is registered, a reset link has been sent."

---

### 2.5 View Profile

| Item | Description |
|------|-------------|
| **Trigger** | User taps Profile icon |
| **UI Elements** | Avatar, Full Name, Email (read-only), Faculty, Programme, Year, Semester, Interests, Digital ID Button, **Application Profile Section** |

#### Application Profile (Pre-filled Data)
> **Purpose**: Data that auto-fills club applications so users don't re-enter info.

| Field | Description |
|-------|-------------|
| Portfolio URL | Link to portfolio/resume |
| Skill Tags | Pre-defined skill chips |
| Bio/About | Short description |

---

### 2.6 Edit Profile

#### Editable Fields
| Field | Editable? | Notes |
|-------|-----------|-------|
| Avatar | ✅ Yes | Upload to Supabase Storage |
| First Name | ❌ No | Fixed for accountability |
| Last Name | ❌ No | Fixed for accountability |
| Email | ❌ No | Fixed (auth identity) |
| Faculty | ❌ No | Fixed for accountability |
| Programme | ❌ No | Fixed for accountability |
| Academic Year | ✅ Yes | 1-4 dropdown |
| Semester | ✅ Yes | 1-3 dropdown |
| Interests | ✅ Yes | Chip selector |
| **Portfolio URL** | ✅ Yes | For applications |
| **Skill Tags** | ✅ Yes | For applications |

#### Business Rules
- `[C8]` Name, Faculty, Programme are **immutable** (accountability).
- `[C9]` Avatar storage: `avatars/{profile_id}/{timestamp}.{ext}`

---

### 2.7 View Digital ID

| Item | Description |
|------|-------------|
| **Trigger** | User taps "Digital ID" on Profile |
| **UI Elements** | QR Code, Student Name, University Logo, Auto-brightness |

#### Business Rules
- `[C10]` QR code is **static** (generated once).
- `[C11]` QR format: `clubso://student/{student_id}`
- `[C12]` Screen brightness auto-maximized when displayed.

---

### 2.8 Change Password

Standard flow: Current Password → New Password → Confirm → Save.

#### Business Rules
- `[C13]` New password must differ from current.
- `[C14]` Complexity: 8+ chars, 1 uppercase, 1 number.

---

### 2.9 Enable/Disable 2FA

| Item | Description |
|------|-------------|
| **Trigger** | User toggles 2FA in Settings |
| **Flow** | Toggle → OTP sent → Verify → Toggle saved |

#### Restrictions
| Role | Can Disable 2FA? |
|------|------------------|
| Admin | ❌ No |
| Club President | ❌ No |
| Others | ✅ Yes |

#### Business Rules
- `[C15]` Admins/Presidents cannot disable 2FA.
- `[C16]` OTP validity: 5 minutes.

---

### 2.10 Deactivate Account

> **Removed from User Control** per user feedback.

| Item | Description |
|------|-------------|
| **Who Can Deactivate** | University Management ONLY |
| **User Action** | Contact management to request deactivation |
| **Reason** | Accountability; prevents abuse |

#### Business Rules
- `[C17]` Students **cannot** self-deactivate.
- `[C18]` Deactivation is a management-level action.

---

### 2.11 Notification Preferences (Settings)

| Item | Description |
|------|-------------|
| **Trigger** | User navigates to Settings → Notifications |
| **UI Elements** | Toggle switches for each notification category |

#### Notification Categories
| Category | Default | Description |
|----------|---------|-------------|
| Event Reminders | ✅ ON | 24h and 1h before registered events |
| Club Announcements | ✅ ON | Posts from joined clubs |
| Application Updates | ✅ ON | Club application approved/rejected |
| Waitlist Promotions | ✅ ON | Moved from waitlist to registered |
| Badge Earned | ✅ ON | New badge notifications |
| Emergency Alerts | 🔒 Always ON | Cannot disable (safety critical) |

#### Business Rules
- `[C19]` Emergency Alerts **cannot be disabled** (safety requirement).
- `[C20]` Preferences stored in user settings table.
- `[C21]` Changes apply immediately (no save button needed).

---

### 2.12 View Other Profiles

| Item | Description |
|------|-------------|
| **Trigger** | User taps on another student's name/avatar |
| **Visibility** | **Public** - Students can view other profiles |
| **Visible Fields** | Name, Avatar, Faculty, Programme, Interests, **Displayed Badges**, Clubs joined, Events attended |
| **Hidden Fields** | Email, Portfolio URL (private) |

> **Navigation Loop Prevention**: When viewing another user's profile, clicking on their clubs/events should NOT allow infinite navigation depth. Limit to:
> - Profile → Club Detail (no participant list)
> - Profile → Event Detail (no participant list from here)

---

### 2.13 Manage Badges

| Item | Description |
|------|-------------|
| **Trigger** | User navigates to Profile → My Badges |
| **UI Elements** | Grid of all earned badges, Showcase selector |

#### Badge Display Options
| Setting | Description |
|---------|-------------|
| **Showcase Badges** | Select up to 3 badges to display prominently on profile |
| **Hide/Show** | Toggle visibility of individual badges |
| **Badge Details** | Tap to view: name, description, earned date, source |

#### Flow
```
1. User opens "My Badges"
2. System displays all earned badges
3. User taps on a badge to view details
4. User can toggle "Show on Profile" for each badge
5. User can select up to 3 "Showcase" badges
```

#### Business Rules
- `[C22]` Maximum **3 showcase badges** displayed prominently on profile.
- `[C23]` All badges visible by default; user can hide specific ones.
- `[C24]` Hidden badges still count for stats, just not displayed to others.

---

## 3. Summary of Business Rules

| ID | Rule |
|----|------|
| C1 | Only registered university domains allowed |
| C2 | OTP verification before account creation |
| C3 | Don't reveal account existence until CAPTCHA passed |
| C4 | Student record created with academic data |
| C5 | Admins/Presidents must have 2FA |
| C6 | 5 failed logins = 5-minute lockout |
| C7 | Don't reveal if email exists (password reset) |
| C8 | Name, Faculty, Programme immutable |
| C9 | Avatar storage path format |
| C10 | QR code is static |
| C11 | QR format: `clubso://student/{id}` |
| C12 | Auto-brightness for Digital ID |
| C13 | New password must differ from current |
| C14 | Password complexity requirements |
| C15 | Admins/Presidents cannot disable 2FA |
| C16 | OTP validity: 5 minutes |
| C17 | Students cannot self-deactivate |
| C18 | Deactivation is management action |

---

## 4. Resolved Questions

| Question | Resolution |
|----------|------------|
| Student ID String | **Optional** - not required for system access |
| Guest Mode | **Dev only** - not in final build |
| Delete Account (GDPR) | **Management issue** - not user-facing |
| Profile Visibility | **Can view** - students can see other profiles |

---

*Document updated based on user consultation feedback.*
