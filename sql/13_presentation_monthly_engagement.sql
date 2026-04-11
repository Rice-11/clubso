-- ============================================================
-- PRESENTATION: MONTHLY ENGAGEMENT CHART DATA — CLUBSO
-- ============================================================
-- Seeds approved events + event_registrations for the last
-- 5 months so the Dashboard engagement bar chart shows a
-- realistic growth trend instead of an empty/flat chart.
--
-- RPC: get_monthly_engagement(months_back=5, p_university_id)
--   counts event_registrations grouped by event.start_time month
--   Window: now() - 5 months = Nov 2025 → Apr 2026
--
-- Target trend (total registrations per month):
--   Nov 2025 →  30 regs  (baseline)
--   Dec 2025 →  45 regs
--   Jan 2026 →  55 regs
--   Feb 2026 →  70 regs
--   Mar 2026 →  90 regs  (semester ramp-up)
--   Apr 2026 → 110 regs  (current month — highest, shown in brand colour)
--
-- Uses [ENG-DEMO] prefix. Safe to re-run.
-- ============================================================

DO $$
DECLARE
  v_uni_id    uuid;
  v_venue_id  uuid;
  v_creator   uuid;
  v_students  uuid[];
  v_club_ids  uuid[];
  v_club_id   uuid;
  v_event_id  uuid;
  v_month_ts  timestamptz;
  v_reg_count int;
  v_i         int;
  v_j         int;

  -- Target registrations per month (index 0–5 = Nov–Apr)
  v_targets   int[] := ARRAY[30, 45, 55, 70, 90, 110];

  -- Month offsets from current month start
  -- months_back=5 → window starts at (date_trunc('month', now()) - 5 months)
  -- which is 2025-11-01 when current month = April 2026
  v_month_offsets int[] := ARRAY[5, 4, 3, 2, 1, 0];
BEGIN
  SELECT id INTO v_uni_id FROM universities LIMIT 1;

  SELECT id INTO v_venue_id
    FROM venues WHERE is_available = true ORDER BY name LIMIT 1;

  SELECT owner_id INTO v_creator
    FROM club WHERE owner_id IS NOT NULL LIMIT 1;
  IF v_creator IS NULL THEN
    SELECT id INTO v_creator FROM profile LIMIT 1;
  END IF;

  -- Collect up to 8 student IDs for registrations
  SELECT array_agg(s.id) INTO v_students
    FROM (SELECT id FROM student WHERE university_id = v_uni_id LIMIT 8) s;

  IF v_students IS NULL OR array_length(v_students, 1) = 0 THEN
    RAISE EXCEPTION 'No students found for university %. Run student seed first.', v_uni_id;
  END IF;

  -- Collect club IDs for spreading events across clubs
  SELECT array_agg(id) INTO v_club_ids
    FROM (SELECT id FROM club WHERE university_id = v_uni_id ORDER BY name LIMIT 6) s;

  -- ── Cleanup ─────────────────────────────────────────────────
  DELETE FROM event_registrations er
    USING event e
    WHERE er.event_id = e.id AND e.title LIKE '[ENG-DEMO] %';
  DELETE FROM event WHERE title LIKE '[ENG-DEMO] %';

  -- ── Insert one event per month with the target registrations ─
  FOR v_i IN 1..6 LOOP
    v_month_ts  := date_trunc('month', now()) - (v_month_offsets[v_i] || ' months')::interval + interval '15 days 10 hours';
    v_reg_count := v_targets[v_i];

    -- Spread across clubs (rotate)
    v_club_id   := v_club_ids[ ((v_i - 1) % array_length(v_club_ids, 1)) + 1 ];

    v_event_id  := gen_random_uuid();

    INSERT INTO event (
      id, created_by_id, club_id, venue_id,
      title, description, event_type,
      start_time, end_time, status, capacity,
      registered_count, university_id
    ) VALUES (
      v_event_id, v_creator, v_club_id, v_venue_id,
      format('[ENG-DEMO] Month-%s Flagship Event', v_i),
      format('Engagement demo event for month offset -%s.', v_month_offsets[v_i]),
      CASE (v_i % 3) WHEN 0 THEN 'Workshop' WHEN 1 THEN 'Seminar' ELSE 'Social' END,
      v_month_ts,
      v_month_ts + interval '3 hours',
      CASE WHEN v_month_ts < now() THEN 'completed' ELSE 'published' END,
      150,
      v_reg_count,
      v_uni_id
    );

    -- Insert actual event_registration rows (capped at student count)
    FOR v_j IN 1..LEAST(v_reg_count, array_length(v_students, 1)) LOOP
      INSERT INTO event_registrations (
        id, event_id, student_id, _status, registered_at
      ) VALUES (
        gen_random_uuid(),
        v_event_id,
        v_students[v_j],
        'registered',
        v_month_ts - interval '3 days'
      )
      ON CONFLICT DO NOTHING;
    END LOOP;

    RAISE NOTICE 'Month offset -% (event at %): % regs', v_month_offsets[v_i], v_month_ts, v_reg_count;
  END LOOP;

  RAISE NOTICE '';
  RAISE NOTICE '✅ Engagement chart data seeded (6 months, Nov 2025 – Apr 2026)';
  RAISE NOTICE '   Bar chart should show growth: 30 → 45 → 55 → 70 → 90 → 110';
END $$;
