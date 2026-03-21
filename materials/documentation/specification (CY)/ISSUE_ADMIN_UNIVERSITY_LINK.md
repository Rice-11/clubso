# Issue: Admin Account Not Linked to TAR UMT

> **Reported by**: Chuan You
> **Date**: 2026-03-20
> **Severity**: High — Admin features scoped to a university (announcements, club approvals, event queue) will silently target the wrong university or fail entirely.

---

## Summary

The `admin@tarumt.edu` account exists and can log in, but has no university association in the database. The `AdminContentService` currently resolves university by grabbing whichever row sorts first (`.limit(1)`) — with 36 universities in the table this will consistently pick the wrong one. The fix is to add a nullable `university_id` column to the `profile` table (populated only for admin accounts), so the university is available the moment the profile loads after login — **no login flow changes required**.

---

## Current Database State

### `auth.users`

| Field | Value |
|---|---|
| `id` | `819adfcb-8f02-4b31-9dec-d48305712df7` |
| `email` | `admin@tarumt.edu` |
| `confirmed_at` | 2026-02-09 |
| `last_sign_in_at` | 2026-03-20 ✅ (login works) |

### `profile`

| Field | Value | Expected |
|---|---|---|
| `id` | `c0597a65-3cd3-4643-9f30-5a547ca71f51` | — |
| `user_id` | `819adfcb-8f02-4b31-9dec-d48305712df7` | — |
| `full_name` | Chuan You | — |
| `email` | `admin@tarumt.edu` | — |
| `role` | `super_admin` ✅ | `super_admin` |
| `is_admin` | **`false`** ❌ | `true` |
| `university_id` | **column does not exist** ❌ | UUID → `universities` |

### `universities` — TAR UMT row

| Field | Value |
|---|---|
| `id` | `8bae6786-cc56-4b7c-8e48-12527bfac86c` |
| `name` | TAR University of Management & Tech |
| `domain` | `student.tarc.edu.my` |
| `abbreviation` | TAR UMT |

---

## Schema Change — New `admin_user` table

Mirrors the existing `student` table pattern. `profile` is the base identity for all users. Domain-specific tables extend it:

```
profile (base identity)
  ├── student    — extends profile for students (has university_id, academic data)
  └── admin_user — extends profile for admins   (has university_id)
```

### `admin_user` table (new)

| Column | Type | Nullable | Notes |
|---|---|---|---|
| `id` | UUID | NOT NULL | PK |
| `profile_id` | UUID | NOT NULL | FK → `profile(id)` ON DELETE CASCADE |
| `university_id` | UUID | NOT NULL | FK → `universities(id)` |
| `created_at` | TIMESTAMPTZ | NOT NULL | Default `now()` |

### Seeded row

| Field | Value |
|---|---|
| `profile_id` | `c0597a65-3cd3-4643-9f30-5a547ca71f51` (Chuan You) |
| `university_id` | `8bae6786-cc56-4b7c-8e48-12527bfac86c` (TAR UMT) |

---

## How the Login Flow Is Affected

The login screen and router are unchanged — they still check `role == 'super_admin'` on the profile. The only difference is that after routing to `/dashboard`, admin features resolve university by joining `profile → admin_user → universities` instead of the broken `.limit(1)` hack.

```
Before:
  Login → load profile → role == 'super_admin' → /dashboard
  (AdminContentService queries universities.limit(1) → random university)

After:
  Login → load profile → role == 'super_admin' → /dashboard
  (Admin features join profile → admin_user → universities → correct university)
```

---

## Issues & Fixes

### Issue 1 — `is_admin` is `false`

The admin profile has `is_admin = false`, contradicting the spec (`admin login context.md §2.1`). The router checks `role == 'super_admin'` so login is not broken today, but any RLS policy or future guard that uses the `is_admin` flag will misidentify this account.

**Fix (SQL only, no code change):**
```sql
UPDATE profile
SET is_admin = true
WHERE id = 'c0597a65-3cd3-4643-9f30-5a547ca71f51';
```

---

### Issue 2 — No `university_id` on profile / `.limit(1)` hack

**File**: `lib/features/admin/dashboard/services/admin_content_service.dart:67–77`

```dart
// BROKEN — picks a random university from 36 rows
final uniRow = await SupabaseService.from(Tables.universities)
    .select('id')
    .limit(1)
    .maybeSingle();
```

**Fix — Migration (already applied):**
```sql
CREATE TABLE admin_user (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id    UUID NOT NULL REFERENCES profile(id) ON DELETE CASCADE,
  university_id UUID NOT NULL REFERENCES universities(id),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO admin_user (profile_id, university_id)
VALUES (
  'c0597a65-3cd3-4643-9f30-5a547ca71f51',  -- Chuan You
  '8bae6786-cc56-4b7c-8e48-12527bfac86c'   -- TAR UMT
);
```

**Fix — `AdminContentService`:** resolve university by joining `admin_user` instead of `.limit(1)`:
```dart
// Replace the .limit(1) block with:
final adminRow = await SupabaseService.from('admin_user')
    .select('university_id')
    .eq('profile_id', adminProfileId)
    .single();

final universityId = adminRow['university_id'] as String;
```

---

### Issue 3 — Email domain mismatch (low priority)

`admin@tarumt.edu` → domain `tarumt.edu`
TAR UMT in `universities` → domain `student.tarc.edu.my`

These don't match. Domain-based university resolution returns nothing for the admin. Once Issue 2 is done (university stored directly on profile), domain matching is never needed for admins so this becomes a non-issue. No action required unless domain-based lookup is explicitly added later.

---

## Impact Summary

| Symptom | Root Cause | Priority |
|---|---|---|
| Admin features scope to wrong university | Issue 2 — `.limit(1)` resolution | **High** |
| `is_admin` flag inconsistent with spec | Issue 1 — flag not set | **Medium** |
| Domain-based lookup returns no university | Issue 3 — email domain mismatch | Low (resolved by Issue 2) |

---

## Recommended Fix Order

1. **Issue 2 migration** — add `university_id` to `profile`, seed admin row. Root fix.
2. **Issue 2 code** — update `ProfileModel` + `AdminContentService` + any other admin repository using `.limit(1)`.
3. **Issue 1** — one-line SQL, set `is_admin = true`.

---

## Files to Change

| File | Change |
|---|---|
| Supabase migration | ✅ Already applied — `admin_user` table created, seeded, `is_admin = true` set |
| `lib/features/admin/dashboard/services/admin_content_service.dart` | Replace `.limit(1)` with `admin_user` join |
| Any other admin repository using `.limit(1)` for university | Same swap |

## Files That Do NOT Change

| File | Reason |
|---|---|
| Login screens | Auth flow unchanged |
| `lib/core/router/auth_guard.dart` | Still checks `role == 'super_admin'` |
| Student-side repositories | Still resolve university via `student` table join |
| Registration flow | Unchanged |
