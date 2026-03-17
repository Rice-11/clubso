-- ============================================================
-- HEALTHY CLUB DATA SEED  —  CLUBSO
-- ============================================================
-- Run this in the Supabase SQL Editor.
--
-- Creates approved events + event_registrations for 3 clubs so
-- they score in the ELITE tier (80+) on the Club Health Monitor.
--
-- Health Score Formula (from health_score.dart):
--   Recency     (30%)  — events in the last 30 days  (cap: 4)
--   Engagement  (40%)  — registrations ÷ registrations (100%*)
--   Consistency (30%)  — distinct active months ÷ 6
--
-- * NOTE: Attendance tracking is not yet implemented, so the
--   provider assumes all registrants attended (line 79 of
--   club_health_providers.dart).  This means engagement will
--   always be 100% when registrations exist.
--
-- Target scores for each club:
--   Recency     = 4/4  → 100 → weighted 30
--   Engagement  = 100% → 100 → weighted 40
--   Consistency = 5/6  →  83 → weighted 25
--   Total ≈ 95  → ELITE ✅
-- ============================================================

DO $$
DECLARE
  -- We will pick 3 clubs dynamically
  v_club_ids   uuid[];
  v_club_id    uuid;
  v_venue_id   uuid;

  -- Profile / student IDs (from your provided list)
  v_students   uuid[] := ARRAY[
    '17c21866-ae13-488a-b700-fb8336866f05',
    '5dd32a0e-b0a5-4c92-bd06-ee1c0c4da5f4',
    '324f0de4-27a4-4a21-8667-4697fcc7f01e',
    'a20551c7-03e1-42f1-9885-9873b7b22c80',
    'e9bfa256-8fec-4dd2-9926-2ab62c525289',
    '2662c581-eef8-4dba-831e-24c6d7b48800',
    'f7a3a561-717f-431f-b1dd-7b224363086d'
  ];

  v_creator    uuid := '17c21866-ae13-488a-b700-fb8336866f05';

  -- Loop variables
  v_event_id   uuid;
  v_i          int;
  v_j          int;

BEGIN
  -- ── Pick a venue for these events ────────────────────────
  SELECT id INTO v_venue_id
    FROM venues
   WHERE is_available = true
   LIMIT 1 OFFSET 2;

  IF v_venue_id IS NULL THEN
    SELECT id INTO v_venue_id FROM venues LIMIT 1;
  END IF;

  -- ── Pick 3 clubs (offset by 5 so we get different clubs) ─
  SELECT array_agg(id) INTO v_club_ids
    FROM (SELECT id FROM club ORDER BY name LIMIT 3 OFFSET 5) sub;

  -- Fallback: if fewer than 3, just take first 3
  IF array_length(v_club_ids, 1) IS NULL OR array_length(v_club_ids, 1) < 3 THEN
    SELECT array_agg(id) INTO v_club_ids
      FROM (SELECT id FROM club ORDER BY name LIMIT 3) sub;
  END IF;

  -- ============================================================
  -- INSERT EVENTS FOR EACH CLUB
  -- ============================================================
  FOR v_i IN 1..3 LOOP
    v_club_id := v_club_ids[v_i];

    -- ── Month 1: September 2025 ────────────────────────────
    v_event_id := gen_random_uuid();
    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, start_time, end_time, status, capacity, registered_count
    ) VALUES (
      v_event_id, v_creator, v_club_id, v_venue_id,
      'Welcome Night (Sep)',
      '2025-09-15 18:00:00+08', '2025-09-15 20:00:00+08',
      'approved', 50, 5
    );
    FOR v_j IN 1..5 LOOP
      INSERT INTO event_registrations (id, event_id, student_id, _status, registered_at)
      VALUES (gen_random_uuid(), v_event_id, v_students[v_j], 'registered', '2025-09-14 12:00:00+08');
    END LOOP;

    -- ── Month 2: October 2025 ──────────────────────────────
    v_event_id := gen_random_uuid();
    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, start_time, end_time, status, capacity, registered_count
    ) VALUES (
      v_event_id, v_creator, v_club_id, v_venue_id,
      'Technical Workshop (Oct)',
      '2025-10-10 14:00:00+08', '2025-10-10 16:00:00+08',
      'approved', 40, 6
    );
    FOR v_j IN 1..6 LOOP
      INSERT INTO event_registrations (id, event_id, student_id, _status, registered_at)
      VALUES (gen_random_uuid(), v_event_id, v_students[v_j], 'registered', '2025-10-09 10:00:00+08');
    END LOOP;

    -- ── Month 3: November 2025 ─────────────────────────────
    v_event_id := gen_random_uuid();
    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, start_time, end_time, status, capacity, registered_count
    ) VALUES (
      v_event_id, v_creator, v_club_id, v_venue_id,
      'Guest Speaker Series (Nov)',
      '2025-11-20 10:00:00+08', '2025-11-20 12:00:00+08',
      'approved', 60, 7
    );
    FOR v_j IN 1..7 LOOP
      INSERT INTO event_registrations (id, event_id, student_id, _status, registered_at)
      VALUES (gen_random_uuid(), v_event_id, v_students[v_j], 'registered', '2025-11-19 09:00:00+08');
    END LOOP;

    -- ── Month 4: January 2026 (skip Dec for realism) ───────
    v_event_id := gen_random_uuid();
    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, start_time, end_time, status, capacity, registered_count
    ) VALUES (
      v_event_id, v_creator, v_club_id, v_venue_id,
      'New Year Kickoff (Jan)',
      '2026-01-15 15:00:00+08', '2026-01-15 17:00:00+08',
      'approved', 45, 5
    );
    FOR v_j IN 1..5 LOOP
      INSERT INTO event_registrations (id, event_id, student_id, _status, registered_at)
      VALUES (gen_random_uuid(), v_event_id, v_students[v_j], 'registered', '2026-01-14 10:00:00+08');
    END LOOP;

    -- ── Month 5 (Recent): Feb/Mar 2026 — FOUR events ───────
    -- These 4 events fall in the last 30 days → Recency = 100%

    -- Recent Event 1
    v_event_id := gen_random_uuid();
    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, start_time, end_time, status, capacity, registered_count
    ) VALUES (
      v_event_id, v_creator, v_club_id, v_venue_id,
      'Weekly Meetup #1 (Feb)',
      '2026-02-03 16:00:00+08', '2026-02-03 17:30:00+08',
      'approved', 30, 4
    );
    FOR v_j IN 1..4 LOOP
      INSERT INTO event_registrations (id, event_id, student_id, _status, registered_at)
      VALUES (gen_random_uuid(), v_event_id, v_students[v_j], 'registered', '2026-02-02 12:00:00+08');
    END LOOP;

    -- Recent Event 2
    v_event_id := gen_random_uuid();
    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, start_time, end_time, status, capacity, registered_count
    ) VALUES (
      v_event_id, v_creator, v_club_id, v_venue_id,
      'Weekly Meetup #2 (Feb)',
      '2026-02-10 16:00:00+08', '2026-02-10 17:30:00+08',
      'approved', 30, 5
    );
    FOR v_j IN 1..5 LOOP
      INSERT INTO event_registrations (id, event_id, student_id, _status, registered_at)
      VALUES (gen_random_uuid(), v_event_id, v_students[v_j], 'registered', '2026-02-09 12:00:00+08');
    END LOOP;

    -- Recent Event 3
    v_event_id := gen_random_uuid();
    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, start_time, end_time, status, capacity, registered_count
    ) VALUES (
      v_event_id, v_creator, v_club_id, v_venue_id,
      'Hackathon Prep (Feb)',
      '2026-02-17 10:00:00+08', '2026-02-17 13:00:00+08',
      'approved', 35, 6
    );
    FOR v_j IN 1..6 LOOP
      INSERT INTO event_registrations (id, event_id, student_id, _status, registered_at)
      VALUES (gen_random_uuid(), v_event_id, v_students[v_j], 'registered', '2026-02-16 10:00:00+08');
    END LOOP;

    -- Recent Event 4
    v_event_id := gen_random_uuid();
    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, start_time, end_time, status, capacity, registered_count
    ) VALUES (
      v_event_id, v_creator, v_club_id, v_venue_id,
      'Skills Showcase (Feb)',
      '2026-02-24 14:00:00+08', '2026-02-24 17:00:00+08',
      'approved', 50, 7
    );
    FOR v_j IN 1..7 LOOP
      INSERT INTO event_registrations (id, event_id, student_id, _status, registered_at)
      VALUES (gen_random_uuid(), v_event_id, v_students[v_j], 'registered', '2026-02-23 09:00:00+08');
    END LOOP;

    RAISE NOTICE '✅ Club % → 8 events, 45 registrations (expected score ≈ 95, ELITE)', v_club_id;
  END LOOP;

  RAISE NOTICE '';
  RAISE NOTICE '🎯 Summary: 3 clubs × 8 events = 24 events inserted';
  RAISE NOTICE '🎯 Summary: 3 clubs × 45 registrations = 135 registrations inserted';
  RAISE NOTICE '';
  RAISE NOTICE '📊 Expected health scores:';
  RAISE NOTICE '   Recency     = 4 events in 30 days → 100 (weight 30%%)';
  RAISE NOTICE '   Engagement  = 100%% attendance    → 100 (weight 40%%)';
  RAISE NOTICE '   Consistency = 5/6 months          →  83 (weight 30%%)';
  RAISE NOTICE '   Total ≈ 95 → ELITE tier ✅';
END $$;
