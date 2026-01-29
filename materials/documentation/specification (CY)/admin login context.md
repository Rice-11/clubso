# Admin Portal Implementation Handover

> **Purpose**: Cross-team documentation for Admin Portal implementation  
> **Audience**: Teammate implementing the Web-Based Admin Dashboard  
> **Last Updated**: 2026-01-28

---

## 1. Shared Architecture Overview

Both the **Mobile App** (Student/Leader) and **Admin Portal** (Web) share a **single Supabase backend**.

```
┌─────────────────┐       ┌─────────────────┐
│   Mobile App    │       │  Admin Portal   │
│ (Flutter)       │       │  (Flutter Web)  │
│                 │       │                 │
│ • Students      │       │ • University    │
│ • Club Leaders  │       │   Admins        │
└────────┬────────┘       └────────┬────────┘
         │                         │
         └──────────┬──────────────┘
                    │
          ┌─────────▼─────────┐
          │     Supabase      │
          │ • Auth            │
          │ • Database        │
          │ • Storage         │
          │ • Edge Functions  │
          └───────────────────┘
```

---

## 2. User Types & Authentication

### 2.1 Profile Table Structure
All users share the `profiles` table with an `is_admin` flag.

| Column | Type | Purpose |
|--------|------|---------|
| `id` | UUID | Supabase Auth UID (PK) |
| `university_id` | UUID | FK to universities |
| `email` | String | University email |
| `first_name` | String | Real name |
| `last_name` | String | Real name |
| `is_active` | Boolean | Account status |
| `is_admin` | Boolean | **Admin flag** |

### 2.2 Platform Access Rules

| User Type | `is_admin` | Mobile App | Admin Portal |
|-----------|------------|------------|--------------|
| Student | `false` | ✅ | ❌ |
| Club Leader | `false` | ✅ | ❌ |
| Admin | `true` | ❌ | ✅ |

### 2.3 Critical Implementation Notes

#### Mobile App Behavior
When a user tries to register on Mobile App:
1. Check if email exists in `profiles` with `is_admin = true`
2. If yes → Block registration: *"This email is registered as an administrator. Please use the Admin Portal."*

#### Admin Portal Behavior  
When a user tries to register on Admin Portal:
1. Check if email exists in `profiles` with `is_admin = false`  
2. If yes → Block registration: *"This email is registered as a student account. Please use the Mobile App."*

> **Important**: Admins are NOT created through self-registration. They must be created by existing admins or seeded in the database.

---

## 3. Admin Registration Flow

Admins should **NOT self-register**. Recommended flow:

```
1. Super Admin logs into Admin Portal
2. Navigates to "User Management" → "Add Admin"
3. Enters new admin's university email
4. System creates Profile with is_admin = true
5. System sends invite email with password setup link
6. New admin clicks link → Sets password → Account active
```

---

## 4. 2FA Implementation (Shared)

Both platforms use **Email OTP** as 2FA (Supabase doesn't have native TOTP).

### 4.1 Who Requires 2FA?
| Role | 2FA | Can Disable? |
|------|-----|--------------|
| Admin | **Mandatory** | ❌ No |
| Club President | **Mandatory** | ❌ No |
| Student | Optional | ✅ Yes |

### 4.2 How to Implement
1. Store `is_2fa_enabled` in profile or settings table
2. After password auth succeeds, check this flag
3. If `true` → Call `supabase.auth.signInWithOtp({ email })`
4. User enters OTP from email → Verify → Complete login

---

## 5. Database Schema Notes

### 5.1 Student Table (Mobile Only)
The `student` table extends `profiles` for academic data. **Admins do NOT have student records.**

| Column | Type | Notes |
|--------|------|-------|
| `id` | UUID | PK |
| `profile_id` | UUID | FK to profiles |
| `faculty` | text | |
| `programme` | text | |
| `intake_year` | int4 | |
| `current_year` | int4 | |
| `current_sem` | int4 | |
| `qr_code` | text | Digital ID |
| `interests` | _text | Array |
| `student_email` | text | Redundant? |
| `skill_tags` | _text | For applications |
| `portfolio_url` | text | For applications |

### 5.2 Club Application Table
Used by Mobile App when students apply to clubs.

| Column | Type | Notes |
|--------|------|-------|
| `id` | UUID | PK |
| `club_id` | UUID | FK |
| `student_id` | UUID | FK |
| `reviewed_by` | UUID | Leader who reviewed |
| `_motivation` | text | Application essay |
| `_contribution` | text | Application essay |
| `skill_tags` | _text | Pre-filled from profile |
| `portfolio_url` | text | Pre-filled from profile |
| `commitment_level` | text | |
| `pref_department` | text | Preferred department |
| `decline_reason` | text | If rejected |
| `_status` | text | Enum: pending/approved/rejected |

---

## 6. Admin-Specific Features

These features are **Admin Portal only** (not in Mobile App):

| Feature | Description |
|---------|-------------|
| Ghost Club Detector | Algorithm monitoring club health scores |
| Engagement Heatmaps | Data visualization of activity |
| Circuit Breaker | Emergency event cancellation |
| Content Moderation Queue | Review flagged posts/comments |
| User Management | Create/deactivate admins |
| Approval Workflows | Approve new clubs, events |
| Report Generation | PDF/CSV exports |

---

## 7. RLS (Row Level Security) Notes

Ensure RLS policies account for admin access:

```sql
-- Example: Admins can read all profiles
CREATE POLICY "Admins can read all profiles"
ON profiles FOR SELECT
USING (
  auth.uid() IN (
    SELECT id FROM profiles WHERE is_admin = true
  )
);
```

---

## 8. Open Questions for Admin Portal

1. **Admin Hierarchy**: Is there a "Super Admin" vs "Regular Admin" distinction?
2. **Multi-University**: Can an admin manage multiple universities?
3. **Audit Trail**: Should admin actions be logged to `activity_log`?

---

*This document ensures both Mobile App and Admin Portal implementations are compatible.*
