-- ============================================================
-- PRESENTATION: RICH SOCIAL POSTS — CLUBSO
-- ============================================================
-- Populates the mobile social feed with all 4 post types:
--   • announcement  (pinned, club-wide notice)
--   • update        (event-linked update)
--   • gallery       (multi-image post)
--   • poll          (interactive poll with votes)
--
-- Also adds one flagged post for the Live Campus Feed moderation demo.
--
-- Run in Supabase SQL Editor. Safe to re-run (deletes [DEMO-POST] first).
-- ============================================================

DO $$
DECLARE
  v_club_a   uuid;
  v_club_b   uuid;
  v_club_c   uuid;
  v_club_d   uuid;
  v_uni_id   uuid;
  v_poster_a uuid;  -- profile_id of the poster for club_a
  v_poster_b uuid;
  v_poster_c uuid;
  v_poster_d uuid;
  v_event_id uuid;  -- upcoming published event to link an update post to
BEGIN
  SELECT id INTO v_uni_id FROM universities LIMIT 1;

  -- Pick 4 clubs belonging to this university
  SELECT id INTO v_club_a FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1;
  SELECT id INTO v_club_b FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1 OFFSET 1;
  SELECT id INTO v_club_c FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1 OFFSET 2;
  SELECT id INTO v_club_d FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1 OFFSET 3;

  -- Pick profile that owns each club (so posts are authored by club leader)
  SELECT owner_id INTO v_poster_a FROM club WHERE id = v_club_a;
  SELECT owner_id INTO v_poster_b FROM club WHERE id = v_club_b;
  SELECT owner_id INTO v_poster_c FROM club WHERE id = v_club_c;
  SELECT owner_id INTO v_poster_d FROM club WHERE id = v_club_d;

  -- Fallback: use any profile if owner_id is null
  IF v_poster_a IS NULL THEN SELECT id INTO v_poster_a FROM profile LIMIT 1; END IF;
  IF v_poster_b IS NULL THEN SELECT id INTO v_poster_b FROM profile LIMIT 1 OFFSET 1; END IF;
  IF v_poster_c IS NULL THEN SELECT id INTO v_poster_c FROM profile LIMIT 1 OFFSET 2; END IF;
  IF v_poster_d IS NULL THEN SELECT id INTO v_poster_d FROM profile LIMIT 1 OFFSET 3; END IF;

  -- Find an approved/published upcoming event to link the update post
  SELECT id INTO v_event_id
    FROM event
    WHERE status IN ('approved', 'published')
      AND start_time > now()
    ORDER BY start_time
    LIMIT 1;

  -- ── Cleanup previous demo posts ──────────────────────────────
  DELETE FROM post_comments WHERE post_id IN (
    SELECT id FROM posts WHERE title LIKE '[DEMO-POST] %'
  );
  DELETE FROM posts WHERE title LIKE '[DEMO-POST] %';

  -- ════════════════════════════════════════════════════════
  -- 1. PINNED ANNOUNCEMENT — Club A
  -- ════════════════════════════════════════════════════════
  INSERT INTO posts (
    id, club_id, posts_by_id, post_type,
    title, content, is_private,
    moderation_status, is_pinned, like_count,
    created_at
  ) VALUES (
    gen_random_uuid(), v_club_a, v_poster_a, 'announcement',
    '[DEMO-POST] 🎉 Welcome to Semester 2 — Registrations Now Open!',
    'We are thrilled to announce that club registrations for Semester 2 are now officially open! New members are welcome to join us for an exciting lineup of events including workshops, competitions, and networking sessions. Slots are limited — sign up early to secure your spot!',
    false,
    'approved', true, 47,
    now() - interval '2 days'
  );

  -- ════════════════════════════════════════════════════════
  -- 2. UPDATE POST — linked to upcoming event (Club B)
  -- ════════════════════════════════════════════════════════
  INSERT INTO posts (
    id, club_id, posts_by_id, post_type,
    title, content, is_private,
    moderation_status, is_pinned, like_count,
    created_at, event_id
  ) VALUES (
    gen_random_uuid(), v_club_b, v_poster_b, 'update',
    '[DEMO-POST] Venue Change for Upcoming Workshop',
    'Important notice: our upcoming workshop has been moved to the Main Auditorium (Level 3, Block A) due to higher-than-expected registrations. Same date and time. See you there!',
    false,
    'approved', false, 23,
    now() - interval '1 day',
    v_event_id
  );

  -- ════════════════════════════════════════════════════════
  -- 3. GALLERY POST — Club C (multi-image)
  -- ════════════════════════════════════════════════════════
  INSERT INTO posts (
    id, club_id, posts_by_id, post_type,
    title, content, is_private,
    moderation_status, is_pinned, like_count,
    created_at
  ) VALUES (
    gen_random_uuid(), v_club_c, v_poster_c, 'gallery',
    '[DEMO-POST] Highlights from Our Annual Sports Day 🏃‍♂️',
    jsonb_build_object(
      'aspect_ratio', '4:3',
      'images', jsonb_build_array(
        'https://images.unsplash.com/photo-1461896836934-ffe607ba8211?w=800',
        'https://images.unsplash.com/photo-1517649763962-0c623066013b?w=800',
        'https://images.unsplash.com/photo-1574629810360-7efbbe195018?w=800',
        'https://images.unsplash.com/photo-1526676037777-05a232554f77?w=800'
      )
    )::text,
    false,
    'approved', false, 89,
    now() - interval '3 hours'
  );

  -- ════════════════════════════════════════════════════════
  -- 4. POLL POST — Club D (interactive voting)
  -- ════════════════════════════════════════════════════════
  INSERT INTO posts (
    id, club_id, posts_by_id, post_type,
    title, content, is_private,
    moderation_status, is_pinned, like_count,
    created_at
  ) VALUES (
    gen_random_uuid(), v_club_d, v_poster_d, 'poll',
    '[DEMO-POST] 📊 What type of event would you like us to organise next semester?',
    jsonb_build_object(
      'options', jsonb_build_array(
        jsonb_build_object('text', 'Industry Talk / Guest Lecture', 'votes', 34),
        jsonb_build_object('text', 'Hands-on Workshop / Bootcamp', 'votes', 52),
        jsonb_build_object('text', 'Inter-club Sports Tournament', 'votes', 28),
        jsonb_build_object('text', 'Cultural Night & Showcase', 'votes', 19)
      )
    )::text,
    false,
    'approved', false, 15,
    now() - interval '5 hours'
  );

  -- ════════════════════════════════════════════════════════
  -- 5. Second ANNOUNCEMENT — Club B (no pin, recent)
  -- ════════════════════════════════════════════════════════
  INSERT INTO posts (
    id, club_id, posts_by_id, post_type,
    title, content, is_private,
    moderation_status, is_pinned, like_count,
    created_at
  ) VALUES (
    gen_random_uuid(), v_club_b, v_poster_b, 'announcement',
    '[DEMO-POST] Committee Positions Open — Apply by Apr 20',
    'We are recruiting for the following committee roles for Semester 2: Event Coordinator, Marketing Officer, Finance Officer, and Secretary. All registered members are eligible to apply. Submit your application through the app by 20 April 2026.',
    false,
    'approved', false, 31,
    now() - interval '12 hours'
  );

  -- ════════════════════════════════════════════════════════
  -- 6. FLAGGED POST — for Live Campus Feed moderation demo
  -- Appears in admin moderation queue with "flagged" badge
  -- ════════════════════════════════════════════════════════
  INSERT INTO posts (
    id, club_id, posts_by_id, post_type,
    title, content, is_private,
    moderation_status, is_pinned, like_count,
    created_at
  ) VALUES (
    gen_random_uuid(), v_club_c, v_poster_c, 'update',
    '[DEMO-POST] Event Results Announcement',
    'Flagged by on-device moderation for admin review. This post is pending human review before being made visible to all students.',
    false,
    'flagged', false, 0,
    now() - interval '30 minutes'
  );

  RAISE NOTICE '✅ Inserted 6 demo posts:';
  RAISE NOTICE '   1. Pinned Announcement — Club A';
  RAISE NOTICE '   2. Update (event-linked) — Club B';
  RAISE NOTICE '   3. Gallery (4 images) — Club C';
  RAISE NOTICE '   4. Poll (4 options, votes pre-seeded) — Club D';
  RAISE NOTICE '   5. Announcement — Club B';
  RAISE NOTICE '   6. Flagged post — Club C (appears in moderation queue)';
END $$;
