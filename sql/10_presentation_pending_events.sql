-- ============================================================
-- PRESENTATION: PENDING EVENTS WITH VENUE CONFLICTS — CLUBSO
-- ============================================================
-- Run AFTER existing seed scripts.
--
-- Creates future-dated (April–May 2026) pending events that
-- demonstrate the Venue Conflict Engine in the admin Event Queue.
--
-- Conflict scenarios:
--   A) Approved baseline event — Main Auditorium — Apr 25 10:00–12:00
--   B) Pending: direct overlap — Apr 25 11:00–13:00 (CONFLICT)
--   C) Pending: buffer violation — Apr 25 12:05–14:00 (CONFLICT)
--   D) Pending: clean — Apr 25 15:00–17:00 (NO CONFLICT)
--   E) Pending: different venue — Apr 26 (NO CONFLICT)
--   F) Pending: Apr 30 seminar — no overlap (for queue variety)
-- ============================================================

DO $$
DECLARE
  v_venue      uuid;
  v_venue2     uuid;
  v_club_a     uuid;
  v_club_b     uuid;
  v_club_c     uuid;
  v_creator    uuid;
  v_uni_id     uuid;
BEGIN
  -- Pick the university
  SELECT id INTO v_uni_id FROM universities LIMIT 1;

  -- Pick two available venues
  SELECT id INTO v_venue  FROM venues WHERE is_available = true ORDER BY name LIMIT 1;
  SELECT id INTO v_venue2 FROM venues WHERE is_available = true ORDER BY name LIMIT 1 OFFSET 1;
  IF v_venue2 IS NULL THEN v_venue2 := v_venue; END IF;

  -- Pick clubs belonging to this university
  SELECT id INTO v_club_a FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1;
  SELECT id INTO v_club_b FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1 OFFSET 1;
  SELECT id INTO v_club_c FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1 OFFSET 2;

  -- Pick a creator who is a member / owner
  SELECT owner_id INTO v_creator FROM club WHERE owner_id IS NOT NULL LIMIT 1;
  IF v_creator IS NULL THEN
    SELECT id INTO v_creator FROM profile LIMIT 1;
  END IF;

  -- ── Clean up any previous [DEMO] events from this script ──────
  DELETE FROM event_registrations er
    USING event e
    WHERE er.event_id = e.id AND e.title LIKE '[DEMO] %';
  DELETE FROM event WHERE title LIKE '[DEMO] %';

  -- ════════════════════════════════════════════════════════
  -- A) Approved baseline — same venue, Apr 25 10:00–12:00
  -- ════════════════════════════════════════════════════════
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description, event_type,
    start_time, end_time, status, capacity, university_id
  ) VALUES (
    gen_random_uuid(), v_creator, v_club_a, v_venue,
    '[DEMO] Annual Tech Summit 2026',
    'Annual flagship technology summit bringing together student innovators and industry experts. Already approved and locked in.',
    'Workshop',
    '2026-04-25 10:00:00+08', '2026-04-25 12:00:00+08',
    'approved', 120, v_uni_id
  );

  -- ════════════════════════════════════════════════════════
  -- B) Pending: DIRECT OVERLAP — Apr 25 11:00–13:00
  -- ConflictEngine should flag: "Events cannot overlap"
  -- ════════════════════════════════════════════════════════
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description, event_type,
    start_time, end_time, status, capacity, university_id
  ) VALUES (
    gen_random_uuid(), v_creator, v_club_b, v_venue,
    '[DEMO] AI & Machine Learning Workshop',
    'Hands-on workshop on deploying ML models in student projects. (CONFLICT: overlaps with Tech Summit 10:00–12:00)',
    'Workshop',
    '2026-04-25 11:00:00+08', '2026-04-25 13:00:00+08',
    'pending_approval', 60, v_uni_id
  );

  -- ════════════════════════════════════════════════════════
  -- C) Pending: BUFFER VIOLATION — Apr 25 12:05–14:00
  -- ConflictEngine should flag: "15-minute buffer required"
  -- ════════════════════════════════════════════════════════
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description, event_type,
    start_time, end_time, status, capacity, university_id
  ) VALUES (
    gen_random_uuid(), v_creator, v_club_c, v_venue,
    '[DEMO] Entrepreneurship Pitch Competition',
    'Student startup pitches to a panel of industry judges. (BUFFER VIOLATION: starts only 5 min after Tech Summit ends)',
    'Competition',
    '2026-04-25 12:05:00+08', '2026-04-25 14:30:00+08',
    'pending_approval', 80, v_uni_id
  );

  -- ════════════════════════════════════════════════════════
  -- D) Pending: CLEAN — Apr 25 15:00–17:00
  -- ConflictEngine: "No conflicts detected" ✓
  -- ════════════════════════════════════════════════════════
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description, event_type,
    start_time, end_time, status, capacity, university_id
  ) VALUES (
    gen_random_uuid(), v_creator, v_club_a, v_venue,
    '[DEMO] Networking & Closing Ceremony',
    'Post-summit networking session for all participants. (CLEAN: 3 hours after Tech Summit — no conflict)',
    'Social',
    '2026-04-25 15:00:00+08', '2026-04-25 17:00:00+08',
    'pending_approval', 150, v_uni_id
  );

  -- ════════════════════════════════════════════════════════
  -- E) Pending: Different venue — Apr 26 (NO CONFLICT)
  -- Shows the queue handles multi-venue correctly
  -- ════════════════════════════════════════════════════════
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description, event_type,
    start_time, end_time, status, capacity, university_id
  ) VALUES (
    gen_random_uuid(), v_creator, v_club_b, v_venue2,
    '[DEMO] Cultural Night Rehearsal',
    'Rehearsal for the end-of-semester cultural showcase performance. Different venue — clean.',
    'Cultural',
    '2026-04-26 14:00:00+08', '2026-04-26 17:00:00+08',
    'pending_approval', 50, v_uni_id
  );

  -- ════════════════════════════════════════════════════════
  -- F) Pending: May seminar — queue variety
  -- ════════════════════════════════════════════════════════
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description, event_type,
    start_time, end_time, status, capacity, university_id
  ) VALUES (
    gen_random_uuid(), v_creator, v_club_c, v_venue2,
    '[DEMO] Industry Talk: Career in Data Science',
    'Guest lecture by senior data scientist from a leading tech firm. Open to all faculties.',
    'Talk',
    '2026-05-02 10:00:00+08', '2026-05-02 12:00:00+08',
    'pending_approval', 100, v_uni_id
  );

  RAISE NOTICE '✅ Inserted 6 DEMO events:';
  RAISE NOTICE '   A) Approved baseline — Apr 25 10:00–12:00 (venue %))', v_venue;
  RAISE NOTICE '   B) Pending: DIRECT OVERLAP — Apr 25 11:00–13:00 (same venue)';
  RAISE NOTICE '   C) Pending: BUFFER VIOLATION — Apr 25 12:05–14:00 (same venue)';
  RAISE NOTICE '   D) Pending: CLEAN — Apr 25 15:00–17:00 (same venue)';
  RAISE NOTICE '   E) Pending: Different venue — Apr 26 (no conflict)';
  RAISE NOTICE '   F) Pending: May seminar — May 2 (no conflict)';
  RAISE NOTICE '';
  RAISE NOTICE '🎯 Open Event Queue in admin portal to see conflict badges on B and C';
END $$;
