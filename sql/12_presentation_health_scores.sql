-- ============================================================
-- PRESENTATION: CLUB HEALTH SCORE DATA — CLUBSO
-- ============================================================
-- Seeds events + posts in the PREVIOUS SEMESTER window so that
-- the calculate_all_club_health() RPC returns a realistic
-- distribution across all three tiers for the admin dashboard.
--
-- Semester model (anchored 2026-01-06, 14-week semesters):
--   Current semester : ~Feb 2, 2026 → May 11, 2026
--   Previous semester: ~Oct 7, 2025 → Feb 2, 2026  ← official_score window
--
-- Health formula:  Events(40%) + Members(40%) + Posts(20%)
-- Targets:         3 events/sem, 40 members, 10 posts/sem
-- Tiers:           Healthy ≥60 | At Risk 30–59 | Ghost <30
--
-- Seeded distribution (5 clubs):
--   2 × Healthy  — 3 events + 40+ members + 10 posts → score ≈ 100
--   2 × At Risk  — 1–2 events + 15–25 members + 4 posts → score ≈ 35–50
--   1 × Ghost    — 0 events + 3 members + 0 posts → score < 10
--
-- Uses [HS-DEMO] prefix so data is safely removable.
-- ============================================================

DO $$
DECLARE
  -- Semester windows (approximate — adjust ±days if needed)
  v_prev_start  timestamptz := '2025-10-07 00:00:00+08';
  v_prev_end    timestamptz := '2026-02-02 00:00:00+08';

  v_venue_id    uuid;
  v_creator     uuid;
  v_uni_id      uuid;

  -- Picks the target club IDs
  v_healthy_1   uuid;
  v_healthy_2   uuid;
  v_at_risk_1   uuid;
  v_at_risk_2   uuid;
  v_ghost_1     uuid;

  v_event_id    uuid;
  v_t           timestamptz;
  v_i           int;
BEGIN
  SELECT id INTO v_uni_id FROM universities LIMIT 1;

  SELECT id INTO v_venue_id
    FROM venues WHERE is_available = true ORDER BY name LIMIT 1;

  SELECT owner_id INTO v_creator
    FROM club WHERE owner_id IS NOT NULL LIMIT 1;
  IF v_creator IS NULL THEN
    SELECT id INTO v_creator FROM profile LIMIT 1;
  END IF;

  -- Pick 5 different clubs
  SELECT id INTO v_healthy_1 FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1;
  SELECT id INTO v_healthy_2 FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1 OFFSET 1;
  SELECT id INTO v_at_risk_1 FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1 OFFSET 2;
  SELECT id INTO v_at_risk_2 FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1 OFFSET 3;
  SELECT id INTO v_ghost_1   FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 1 OFFSET 4;

  -- ── Cleanup previous HS-DEMO data ────────────────────────────
  DELETE FROM event_registrations er
    USING event e
    WHERE er.event_id = e.id AND e.title LIKE '[HS-DEMO] %';
  DELETE FROM event WHERE title LIKE '[HS-DEMO] %';
  DELETE FROM posts WHERE title LIKE '[HS-DEMO] %';

  -- ════════════════════════════════════════════════════════════
  -- HEALTHY CLUB 1 — full score target
  -- ════════════════════════════════════════════════════════════
  UPDATE club SET member_count = 45 WHERE id = v_healthy_1;

  FOR v_i IN 1..3 LOOP
    v_t := v_prev_start + (v_i * interval '3 weeks');
    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, description, event_type,
      start_time, end_time, status, capacity, university_id
    ) VALUES (
      gen_random_uuid(), v_creator, v_healthy_1, v_venue_id,
      format('[HS-DEMO] H1 Event %s', v_i),
      'Seeded event for Club Health demo.',
      CASE v_i WHEN 1 THEN 'Workshop' WHEN 2 THEN 'Seminar' ELSE 'Social' END,
      v_t, v_t + interval '2 hours',
      'completed', 50, v_uni_id
    );
  END LOOP;

  FOR v_i IN 1..10 LOOP
    INSERT INTO posts (
      id, club_id, posts_by_id, post_type,
      title, content, is_private, moderation_status, is_pinned, like_count,
      created_at
    ) VALUES (
      gen_random_uuid(), v_healthy_1, v_creator, 'announcement',
      format('[HS-DEMO] H1 Post %s', v_i),
      'Demo post for health score seeding.',
      false, 'approved', false, (v_i * 3),
      v_prev_start + (v_i * interval '10 days')
    );
  END LOOP;

  -- ════════════════════════════════════════════════════════════
  -- HEALTHY CLUB 2 — also full score
  -- ════════════════════════════════════════════════════════════
  UPDATE club SET member_count = 52 WHERE id = v_healthy_2;

  FOR v_i IN 1..3 LOOP
    v_t := v_prev_start + (v_i * interval '4 weeks');
    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, description, event_type,
      start_time, end_time, status, capacity, university_id
    ) VALUES (
      gen_random_uuid(), v_creator, v_healthy_2, v_venue_id,
      format('[HS-DEMO] H2 Event %s', v_i),
      'Seeded event for Club Health demo.',
      CASE v_i WHEN 1 THEN 'Competition' WHEN 2 THEN 'Workshop' ELSE 'Talk' END,
      v_t, v_t + interval '3 hours',
      'completed', 60, v_uni_id
    );
  END LOOP;

  FOR v_i IN 1..12 LOOP
    INSERT INTO posts (
      id, club_id, posts_by_id, post_type,
      title, content, is_private, moderation_status, is_pinned, like_count,
      created_at
    ) VALUES (
      gen_random_uuid(), v_healthy_2, v_creator, 'update',
      format('[HS-DEMO] H2 Post %s', v_i),
      'Demo post for health score seeding.',
      false, 'approved', false, (v_i * 2),
      v_prev_start + (v_i * interval '9 days')
    );
  END LOOP;

  -- ════════════════════════════════════════════════════════════
  -- AT-RISK CLUB 1 — partial activity
  -- ════════════════════════════════════════════════════════════
  UPDATE club SET member_count = 18 WHERE id = v_at_risk_1;

  -- Only 1 event in previous semester
  v_t := v_prev_start + interval '6 weeks';
  INSERT INTO event (
    id, created_by_id, club_id, venue_id,
    title, description, event_type,
    start_time, end_time, status, capacity, university_id
  ) VALUES (
    gen_random_uuid(), v_creator, v_at_risk_1, v_venue_id,
    '[HS-DEMO] AR1 Single Event',
    'One event only — club is at risk.',
    'Talk',
    v_t, v_t + interval '2 hours',
    'completed', 30, v_uni_id
  );

  FOR v_i IN 1..4 LOOP
    INSERT INTO posts (
      id, club_id, posts_by_id, post_type,
      title, content, is_private, moderation_status, is_pinned, like_count,
      created_at
    ) VALUES (
      gen_random_uuid(), v_at_risk_1, v_creator, 'update',
      format('[HS-DEMO] AR1 Post %s', v_i),
      'Demo post for health score seeding.',
      false, 'approved', false, v_i,
      v_prev_start + (v_i * interval '3 weeks')
    );
  END LOOP;

  -- ════════════════════════════════════════════════════════════
  -- AT-RISK CLUB 2 — 2 events, low membership
  -- ════════════════════════════════════════════════════════════
  UPDATE club SET member_count = 22 WHERE id = v_at_risk_2;

  FOR v_i IN 1..2 LOOP
    v_t := v_prev_start + (v_i * interval '5 weeks');
    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, description, event_type,
      start_time, end_time, status, capacity, university_id
    ) VALUES (
      gen_random_uuid(), v_creator, v_at_risk_2, v_venue_id,
      format('[HS-DEMO] AR2 Event %s', v_i),
      'Seeded event — at risk tier.',
      'Workshop',
      v_t, v_t + interval '2 hours',
      'completed', 40, v_uni_id
    );
  END LOOP;

  FOR v_i IN 1..3 LOOP
    INSERT INTO posts (
      id, club_id, posts_by_id, post_type,
      title, content, is_private, moderation_status, is_pinned, like_count,
      created_at
    ) VALUES (
      gen_random_uuid(), v_at_risk_2, v_creator, 'announcement',
      format('[HS-DEMO] AR2 Post %s', v_i),
      'Demo post.',
      false, 'approved', false, v_i,
      v_prev_start + (v_i * interval '5 weeks')
    );
  END LOOP;

  -- ════════════════════════════════════════════════════════════
  -- GHOST CLUB — near-zero activity
  -- ════════════════════════════════════════════════════════════
  UPDATE club SET member_count = 3 WHERE id = v_ghost_1;
  -- No events, no posts → score < 10

  RAISE NOTICE '✅ Health score data seeded:';
  RAISE NOTICE '   Healthy 1 (club %): member_count=45, 3 events, 10 posts → score ≈ 100', v_healthy_1;
  RAISE NOTICE '   Healthy 2 (club %): member_count=52, 3 events, 12 posts → score ≈ 100', v_healthy_2;
  RAISE NOTICE '   At Risk 1 (club %): member_count=18, 1 event, 4 posts   → score ≈ 42',  v_at_risk_1;
  RAISE NOTICE '   At Risk 2 (club %): member_count=22, 2 events, 3 posts  → score ≈ 50',  v_at_risk_2;
  RAISE NOTICE '   Ghost     (club %): member_count=3, 0 events, 0 posts   → score < 10',   v_ghost_1;
  RAISE NOTICE '';
  RAISE NOTICE '⚠  official_score = previous_score — data must fall in Oct 7 2025 – Feb 2 2026';
END $$;
