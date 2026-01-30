# RLS Configuration for CLUBSO

> **Current Status**: ❌ RLS DISABLED (Development Mode)

---

## Why Disabled?

RLS is disabled during development to avoid access issues while building features. This is intentional and temporary.

---

## Re-enable for Production

Run this migration before deploying to production:

```sql
-- ============================================================
-- PRODUCTION: Enable RLS on all tables
-- ============================================================

-- Lookup Tables
ALTER TABLE public.badge_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.club_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.document_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.post_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.venue_types ENABLE ROW LEVEL SECURITY;

-- Core Tables
ALTER TABLE public.universities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profile ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student ENABLE ROW LEVEL SECURITY;

-- Club Tables
ALTER TABLE public.club ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.club_application ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.club_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.club_memberships ENABLE ROW LEVEL SECURITY;

-- Event Tables
ALTER TABLE public.event ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_registrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.venues ENABLE ROW LEVEL SECURITY;

-- Social Tables
ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.post_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.moment_bucket ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.moment_photos ENABLE ROW LEVEL SECURITY;

-- Badge Tables
ALTER TABLE public.badges ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.earned_badges ENABLE ROW LEVEL SECURITY;

-- Other Tables
ALTER TABLE public.notification ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_recipient ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.activity_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.leadership_transfer ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.system_settings ENABLE ROW LEVEL SECURITY;
```

---

## RLS Policies to Create

After enabling RLS, you'll need policies for each table. Common patterns:

| Table | Who can READ | Who can WRITE |
|-------|--------------|---------------|
| `profile` | Self + admins | Self only |
| `student` | Self + admins | Self only |
| `club` | Everyone (public) | Club leaders + admins |
| `club_memberships` | Authenticated users | Club leaders |
| `event` | Everyone | Club leaders |
| `posts` | Everyone | Post author + club leaders |

---

## Checklist Before Production

- [ ] Enable RLS on all tables (SQL above)
- [ ] Create policies for each table
- [ ] Test with different user roles
- [ ] Enable leaked password protection in Auth settings
