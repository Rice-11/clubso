-- ============================================================
-- CONFLICTING EVENTS TEST DATA  —  CLUBSO
-- ============================================================
-- Run this in the Supabase SQL Editor.
--
-- Creates THREE conflict scenarios at the SAME venue:
--   1. Direct time overlap   (pending vs approved)
--   2. 15-minute buffer violation (pending vs approved)
--   3. Clean / no conflict   (pending, well-separated)
--
-- The Conflict Engine in venue_engine.dart will flag #1 and #2.
-- ============================================================

DO $$
DECLARE
  -- Real IDs pulled from your database
  v_venue    uuid;
  v_club_a   uuid;
  v_club_b   uuid;

  -- Profile / creator (from your provided list)
  v_creator  uuid := '17c21866-ae13-488a-b700-fb8336866f05';

  -- Generated event IDs (so we can reference them later if needed)
  v_approved_base  uuid := gen_random_uuid();
  v_pending_overlap uuid := gen_random_uuid();
  v_pending_buffer  uuid := gen_random_uuid();
  v_pending_clean   uuid := gen_random_uuid();
BEGIN
  -- ── Pick a real venue (first available) ──────────────────
  SELECT id INTO v_venue
    FROM venues
   WHERE is_available = true
   LIMIT 1;

  IF v_venue IS NULL THEN
    RAISE EXCEPTION 'No available venue found. Insert a venue first.';
  END IF;

  -- ── Pick two real clubs ──────────────────────────────────
  SELECT id INTO v_club_a FROM club ORDER BY name LIMIT 1;
  SELECT id INTO v_club_b FROM club ORDER BY name LIMIT 1 OFFSET 1;

  -- ============================================================
  -- SCENARIO 1 — APPROVED baseline event (10:00 – 12:00)
  -- ============================================================
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description,
    start_time, end_time, status, capacity
  ) VALUES (
    v_approved_base, v_creator, v_club_a, v_venue,
    'AI Research Workshop (Approved)',
    'An approved event that serves as the baseline for conflict testing.',
    '2026-03-05 10:00:00+08',
    '2026-03-05 12:00:00+08',
    'approved',
    50
  );

  -- ============================================================
  -- SCENARIO 2 — PENDING event that DIRECTLY OVERLAPS (11:00 – 13:00)
  -- Starts while the approved event is still running.
  -- Expected: ConflictEngine → "Events cannot overlap"
  -- ============================================================
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description,
    start_time, end_time, status, capacity
  ) VALUES (
    v_pending_overlap, v_creator, v_club_b, v_venue,
    'Coding Bootcamp (PENDING — Direct Overlap!)',
    'This event starts at 11:00, while the approved event runs until 12:00. Direct time overlap.',
    '2026-03-05 11:00:00+08',
    '2026-03-05 13:00:00+08',
    'pending_approval',
    40
  );

  -- ============================================================
  -- SCENARIO 3 — PENDING event that VIOLATES the 15-min buffer
  -- Starts 5 minutes after the approved event ends (12:05).
  -- Buffer requires 12:15 or later.
  -- Expected: ConflictEngine → "15-minute buffer is required"
  -- ============================================================
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description,
    start_time, end_time, status, capacity
  ) VALUES (
    v_pending_buffer, v_creator, v_club_a, v_venue,
    'Tech Talk (PENDING — Buffer Violation!)',
    'Starts at 12:05, only 5 min after the approved event ends at 12:00. Violates the 15-min buffer rule.',
    '2026-03-05 12:05:00+08',
    '2026-03-05 14:00:00+08',
    'pending_approval',
    30
  );

  -- ============================================================
  -- SCENARIO 4 — PENDING event with NO CONFLICT (15:00 – 17:00)
  -- Starts 3 hours after the approved event ends → well clear.
  -- Expected: ConflictEngine → "No conflicts detected"
  -- ============================================================
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description,
    start_time, end_time, status, capacity
  ) VALUES (
    v_pending_clean, v_creator, v_club_b, v_venue,
    'Career Fair (PENDING — No Conflict)',
    'Starts at 15:00, well after the buffer window. Should pass conflict detection cleanly.',
    '2026-03-05 15:00:00+08',
    '2026-03-05 17:00:00+08',
    'pending_approval',
    80
  );

  RAISE NOTICE '✅ Inserted 4 events at venue %', v_venue;
  RAISE NOTICE '   → 1 approved baseline';
  RAISE NOTICE '   → 1 pending direct overlap';
  RAISE NOTICE '   → 1 pending buffer violation';
  RAISE NOTICE '   → 1 pending clean (no conflict)';
END $$;
