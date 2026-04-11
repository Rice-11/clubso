-- ============================================================
-- TODAY & TOMORROW EVENTS — CLUBSO
-- ============================================================
-- Inserts two [DEMO] events at the same venue:
--   Day 1 — Apr 10 2026  15:00–18:00  (today)
--   Day 2 — Apr 11 2026  15:00–18:00  (tomorrow)
--
-- Run this in the Supabase SQL Editor.
-- ============================================================

DO $$
DECLARE
  v_venue    uuid;
  v_club     uuid;
  v_creator  uuid;
  v_uni_id   uuid;
BEGIN
  -- Pick university
  SELECT id INTO v_uni_id FROM universities LIMIT 1;

  -- Pick first available venue
  SELECT id INTO v_venue
    FROM venues
   WHERE is_available = true
   ORDER BY name
   LIMIT 1;

  IF v_venue IS NULL THEN
    RAISE EXCEPTION 'No available venue found. Add a venue first.';
  END IF;

  -- Pick a club from this university
  SELECT id INTO v_club
    FROM club
   WHERE university_id = v_uni_id
   ORDER BY name
   LIMIT 1;

  -- Pick a creator (prefer a club owner, fall back to any profile)
  SELECT owner_id INTO v_creator
    FROM club
   WHERE owner_id IS NOT NULL
   LIMIT 1;

  IF v_creator IS NULL THEN
    SELECT id INTO v_creator FROM profile LIMIT 1;
  END IF;

  -- ── Clean up previous runs of this script ─────────────────
  DELETE FROM event_registrations er
    USING event e
    WHERE er.event_id = e.id
      AND e.title LIKE '[DEMO] TARUMT Hackathon%';
  DELETE FROM event WHERE title LIKE '[DEMO] TARUMT Hackathon%';

  -- ════════════════════════════════════════════════════════
  -- Day 1 — Today: Apr 10 2026  15:00–18:00
  -- ════════════════════════════════════════════════════════
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description, event_type,
    start_time, end_time, status, capacity, university_id
  ) VALUES (
    gen_random_uuid(), v_creator, v_club, v_venue,
    '[DEMO] TARUMT Hackathon 2026 — Day 1: Ideation & Prototyping',
    'Kick off two days of intense innovation! Teams form, brainstorm, and build their initial prototypes with mentors on standby. Participants compete for the Best Innovation and Best UI/UX awards worth RM 3,000 in prizes.',
    'Workshop',
    '2026-04-10 15:00:00+08',
    '2026-04-10 18:00:00+08',
    'approved',
    80,
    v_uni_id
  );

  -- ════════════════════════════════════════════════════════
  -- Day 2 — Tomorrow: Apr 11 2026  15:00–18:00  (same venue)
  -- ════════════════════════════════════════════════════════
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description, event_type,
    start_time, end_time, status, capacity, university_id
  ) VALUES (
    gen_random_uuid(), v_creator, v_club, v_venue,
    '[DEMO] TARUMT Hackathon 2026 — Day 2: Finals & Showcase',
    'Teams present their completed projects to a panel of industry judges. Finalist demos, live Q&A, and awards ceremony. Open to all students as an audience.',
    'Competition',
    '2026-04-11 15:00:00+08',
    '2026-04-11 18:00:00+08',
    'approved',
    80,
    v_uni_id
  );

  RAISE NOTICE '✅ Inserted 2 DEMO events at venue %', v_venue;
  RAISE NOTICE '   Day 1 — Apr 10 2026  15:00–18:00 : TARUMT Hackathon — Ideation & Prototyping';
  RAISE NOTICE '   Day 2 — Apr 11 2026  15:00–18:00 : TARUMT Hackathon — Finals & Showcase';
END $$;
