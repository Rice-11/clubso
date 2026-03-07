# CLUBSO Development Session Context
**Date:** January 13-14, 2026

---

## Session Overview

This session focused on implementing the **multi-step registration flow** and ensuring all **Dart models align with the Supabase database schema**.

---

## 1. Registration Flow Implementation

### Multi-Step Registration Screen
Created `lib/screens/auth/register_screen.dart` with 6 steps:

| Step | Data Collected | Validation |
|------|---------------|------------|
| 1 | Email | University domain validation against `universities` table |
| 2 | First + Last Name | Required fields |
| 3 | Username | Minimum 3 characters |
| 4 | Year/Semester/Major | Dropdowns for academic info |
| 5 | Password | Minimum 6 chars, confirmation match |
| 6 | Interests/Preferences | Multi-select chips for club recommendations |

### Registration Data Flow
On completion, the system creates:
1. **Supabase Auth user** - via `signUpWithEmail()`
2. **Profile record** - in `profile` table with `uni_id` foreign key
3. **Student record** - in `student` table with `profile_id`, `current_year`, `current_sem`, `interests`

### Login Screen Updates
- `lib/screens/auth/login_screen.dart` simplified to handle sign-in only
- "Create Account" button navigates to `RegisterScreen`

---

## 2. Database Schema Alignment

### Critical Issue Resolved
The Dart models were using incorrect column names that didn't match the database. This caused `type 'Null' is not a subtype of type 'String'` errors.

### Column Name Mappings (Model → Database)

**Profile Table (`lib/models/core/profile.dart`):**
| Model Field | Database Column |
|-------------|-----------------|
| `universityId` | `uni_id` |
| `email` | `email` |
| `firstName` | `first_name` |
| `lastName` | `last_name` |
| `username` | `username` |
| `avatarUrl` | `avatar_url` |
| `isActive` | `is_active` |
| `isAdmin` | `is_admin` |

**Student Table (`lib/models/core/student.dart`):**
| Model Field | Database Column |
|-------------|-----------------|
| `profileId` | `profile_id` |
| `faculty` | `faculty` |
| `programme` | `programme` |
| `intakeYear` | `intake_year` |
| `currentYear` | `current_year` |
| `currentSem` | `current_sem` |
| `qrCode` | `qr_code` |
| `studentEmail` | `student_email` |
| `interests` | `interests` (TEXT[]) |

**University Table (`lib/models/core/university.dart`):**
| Model Field | Database Column |
|-------------|-----------------|
| `abbreviatedName` | `abbreviated_name` |
| `emailDomain` | `email_domain` |
| `logoUrl` | `logo_url` |
| `isActive` | `is_active` |

**Club Table (`lib/models/club/club.dart`):**
| Model Field | Database Column |
|-------------|-----------------|
| `universityId` | `uni_id` |
| `clubCategoryId` | `club_category_id` |
| `clubImageUrl` | `club_image_url` |
| `clubBackgroundUrl` | `club_background_url` |
| `eventCount` | `event_count` |
| `memberCount` | `member_count` |
| `isClub` | `is_club` |
| `clubStatus` | `club_status` |
| `healthScore` | `health_score` |

---

## 3. Database Migrations Applied

### Permissions Fix
```sql
GRANT USAGE ON SCHEMA public TO anon;
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT SELECT ON TABLE universities TO anon;
GRANT SELECT, INSERT, UPDATE ON TABLE profile TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE student TO anon, authenticated;
```

### New Columns Added
```sql
ALTER TABLE student 
ADD COLUMN IF NOT EXISTS interests TEXT[] DEFAULT '{}',
ADD COLUMN IF NOT EXISTS student_email TEXT;

ALTER TABLE profile
ADD COLUMN IF NOT EXISTS username TEXT;
```

### RLS Policies Created
- `profile`: Users can insert/update own profile, everyone can read
- `student`: Users can insert/update own student record, everyone can read
- `universities`: Anyone can read (public access for registration)

---

## 4. Font Configuration

**Font Family:** Pretendard (9 weights: 100-900)

**Location:** `font/` directory

**pubspec.yaml Configuration:**
```yaml
flutter:
  fonts:
    - family: Pretendard
      fonts:
        - asset: font/Pretendard-Regular.otf
          weight: 400
        - asset: font/Pretendard-Bold.otf
          weight: 700
        # ... all 9 weights configured
```

**Theme Usage:**
Both light and dark themes in `lib/app.dart` use `fontFamily: 'Pretendard'`

---

## 5. Key Files Modified/Created

| File | Change |
|------|--------|
| `lib/screens/auth/register_screen.dart` | Created: Multi-step registration |
| `lib/screens/auth/login_screen.dart` | Simplified: Login only, nav to register |
| `lib/models/core/profile.dart` | Fixed: `uni_id`, nullable fields |
| `lib/models/core/student.dart` | Recreated: Correct column names |
| `lib/models/core/university.dart` | Recreated: Correct column names |
| `lib/models/club/club.dart` | Recreated: Correct column names |
| `lib/app.dart` | Added: Pretendard font family |
| `pubspec.yaml` | Added: Font asset declarations |

---

## 6. Supabase Project Details

- **Project ID:** `jynbmqyqkxvopwjfpjxb`
- **URL:** `https://jynbmqyqkxvopwjfpjxb.supabase.co`
- **Email Confirmation:** Disabled for development
- **Universities Count:** 31 active records (Malaysian universities)

---

## 7. Current Project State

### Working Features
- User registration with email domain validation
- Auth user creation with profile and student records
- Login/logout functionality
- Home screen with user profile display

### Model Architecture
- **Core:** Profile, Student, University
- **Club:** Club, ClubMembership, ClubApplication, ClubDocument, ClubCategory, LeadershipTransfer
- **Event:** Event, EventRegistration, Venue, VenueBooking, EventCategory, VenueType
- **Social:** Post, PostComment, MomentBucket, MomentPhoto
- **Badges:** Badge, BadgeType, EarnedBadge
- **Admin:** Notification, NotificationRecipient, ParticipationSummary
- **AI:** ChatSession, ChatMessage

### Code Quality
- `flutter analyze lib/` - **No issues found**
- All models use correct snake_case database column names
- Nullable fields properly handled with null-safe parsing

---

## 8. Important Patterns

### Model fromJson Pattern
```dart
factory Model.fromJson(Map<String, dynamic> json) {
  return Model(
    id: json['id'] as String,
    // String? fields with null safety:
    name: json['column_name'] as String? ?? '',
    // Nullable fields:
    optionalField: json['column_name'] as String?,
    // DateTime with null safety:
    createdAt: json['created_at'] != null
        ? DateTime.tryParse(json['created_at'] as String)
        : null,
  );
}
```

### Provider Pattern for Authenticated Data
```dart
final currentProfileProvider = FutureProvider<Profile?>((ref) async {
  final repo = ref.watch(authRepositoryProvider);
  return repo.getCurrentProfile();
});
```

---

## 9. Database Table Reference

Tables in use:
- `universities` (31 records)
- `profile` (linked to auth.users via id)
- `student` (linked to profile via profile_id)
- `club` (linked to university via uni_id)
- `club_membership`, `club_application`, `club_document`, `club_category`
- `event`, `event_registration`, `venue`, `venue_booking`, `event_category`, `venue_type`
- `post`, `post_comment`, `moment_bucket`, `moment_photo`, `post_type`
- `badge`, `badge_type`, `earned_badge`
- `notification`, `notification_recipient`
