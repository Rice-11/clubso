-- ═══════════════════════════════════════════════════════════════
-- CLUBSO Performance RPCs — v2 (Multi-Tenant)
-- Run this in the Supabase SQL Editor to create server-side
-- functions that replace heavy client-side aggregation.
--
-- All RPCs now accept p_university_id UUID to scope results
-- to a single campus (admin_user architecture integration).
-- ═══════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────────────
-- RPC 1: get_dashboard_kpis
-- Replaces: totalClubsStreamProvider, pendingEventsStreamProvider,
--           totalStudentsStreamProvider
-- ─────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_dashboard_kpis(
  p_university_id UUID
)
RETURNS json
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT json_build_object(
    'total_clubs',     (
      SELECT count(*) FROM public.club
      WHERE university_id = p_university_id
    ),
    'pending_events',  (
      SELECT count(*) FROM public.event e
      JOIN public.club c ON c.id = e.club_id
      WHERE e.status = 'pending_approval'
        AND c.university_id = p_university_id
    ),
    'total_students',  (
      SELECT count(*) FROM public.student
      WHERE university_id = p_university_id
    )
  );
$$;

GRANT EXECUTE ON FUNCTION public.get_dashboard_kpis(UUID) TO authenticated;

-- ─────────────────────────────────────────────────────────────
-- RPC 2: get_monthly_engagement
-- Replaces: engagementChartProvider (2 queries + Dart join)
-- ─────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_monthly_engagement(
  months_back      int  DEFAULT 5,
  p_university_id  UUID DEFAULT NULL
)
RETURNS json
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT coalesce(json_agg(row_to_json(t)), '[]'::json)
  FROM (
    SELECT
      to_char(date_trunc('month', e.start_time), 'Mon') AS label,
      count(er.id)::int AS count
    FROM public.event e
    JOIN public.club c ON c.id = e.club_id
    LEFT JOIN public.event_registrations er ON er.event_id = e.id
    WHERE e.start_time >= date_trunc('month', now()) - (months_back || ' months')::interval
      AND (p_university_id IS NULL OR c.university_id = p_university_id)
    GROUP BY date_trunc('month', e.start_time)
    ORDER BY date_trunc('month', e.start_time)
  ) t;
$$;

GRANT EXECUTE ON FUNCTION public.get_monthly_engagement(int, UUID) TO authenticated;

-- ─────────────────────────────────────────────────────────────
-- RPC 3: get_analytics_summary
-- Replaces: analyticsDataProvider (3 queries + 5 for-loops)
-- ─────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_analytics_summary(
  p_university_id UUID DEFAULT NULL
)
RETURNS json
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
AS $$
DECLARE
  result json;
  window_months int := 6;
  window_start timestamptz := date_trunc('month', now()) - (window_months || ' months')::interval;
  included_statuses text[] := ARRAY['approved', 'published', 'completed'];
BEGIN
  WITH scoped_events AS (
    SELECT
      e.id,
      e.title,
      e.event_type,
      e.start_time,
      e.end_time,
      e.venue_id,
      coalesce(e.registered_count, 0)::int AS registrations,
      c.name AS club_name
    FROM public.event e
    JOIN public.club c
      ON c.id = e.club_id
    WHERE e.status::text = ANY(included_statuses)
      AND e.start_time >= window_start
      AND (p_university_id IS NULL OR c.university_id = p_university_id)
  ),
  all_time_events AS (
    SELECT e.id
    FROM public.event e
    JOIN public.club c
      ON c.id = e.club_id
    WHERE e.status::text = ANY(included_statuses)
      AND (p_university_id IS NULL OR c.university_id = p_university_id)
  ),
  attendance_by_event AS (
    SELECT
      er.event_id,
      count(*) FILTER (
        WHERE er.checked_in_at IS NOT NULL
           OR er.status = 'attended'
      )::int AS attendances
    FROM public.event_registrations er
    GROUP BY er.event_id
  ),
  ended_events AS (
    SELECT *
    FROM scoped_events se
    WHERE se.end_time IS NOT NULL
      AND se.end_time <= now()
  )
  SELECT json_build_object(
    'reporting_window_months', window_months,
    'included_event_statuses', included_statuses,
    'total_events', (
      SELECT count(*)::int
      FROM scoped_events
    ),
    'total_events_all_time', (
      SELECT count(*)::int
      FROM all_time_events
    ),
    'total_registrations', (
      SELECT coalesce(sum(se.registrations), 0)::int
      FROM scoped_events se
    ),
    'total_attendances', (
      SELECT coalesce(sum(coalesce(ab.attendances, 0)), 0)::int
      FROM ended_events ee
      LEFT JOIN attendance_by_event ab
        ON ab.event_id = ee.id
    ),
    'success_rate_registrations', (
      SELECT coalesce(sum(ee.registrations), 0)::int
      FROM ended_events ee
    ),
    'success_rate_attendances', (
      SELECT coalesce(sum(coalesce(ab.attendances, 0)), 0)::int
      FROM ended_events ee
      LEFT JOIN attendance_by_event ab
        ON ab.event_id = ee.id
    ),
    'event_type_distribution', (
      SELECT coalesce(
        json_object_agg(coalesce(event_type, 'General'), cnt),
        '{}'::json
      )
      FROM (
        SELECT se.event_type, count(*)::int AS cnt
        FROM scoped_events se
        GROUP BY se.event_type
      ) sub
    ),
    'venue_utilization', (
      SELECT coalesce(
        json_agg(
          json_build_object('name', venue_name, 'count', cnt)
          ORDER BY cnt DESC
        ),
        '[]'::json
      )
      FROM (
        SELECT v.name AS venue_name, count(*)::int AS cnt
        FROM scoped_events se
        JOIN public.venues v
          ON v.id = se.venue_id
        WHERE se.venue_id IS NOT NULL
        GROUP BY v.name
        ORDER BY cnt DESC
      ) sub
    ),
    'monthly_events', (
      SELECT coalesce(
        json_agg(
          json_build_object('label', month_label, 'count', cnt)
          ORDER BY month_ts
        ),
        '[]'::json
      )
      FROM (
        SELECT
          to_char(date_trunc('month', se.start_time), 'Mon') AS month_label,
          date_trunc('month', se.start_time) AS month_ts,
          count(*)::int AS cnt
        FROM scoped_events se
        GROUP BY date_trunc('month', se.start_time)
        ORDER BY date_trunc('month', se.start_time)
      ) sub
    ),
    'monthly_engagement', (
      SELECT coalesce(
        json_agg(
          json_build_object('label', month_label, 'count', cnt)
          ORDER BY month_ts
        ),
        '[]'::json
      )
      FROM (
        SELECT
          to_char(date_trunc('month', se.start_time), 'Mon') AS month_label,
          date_trunc('month', se.start_time) AS month_ts,
          coalesce(sum(se.registrations), 0)::int AS cnt
        FROM scoped_events se
        GROUP BY date_trunc('month', se.start_time)
        ORDER BY date_trunc('month', se.start_time)
      ) sub
    ),
    'total_student_hours', (
      SELECT coalesce(
        round(
          sum(
            coalesce(ab.attendances, 0)
            * EXTRACT(EPOCH FROM (ee.end_time - ee.start_time)) / 3600.0
          )::numeric,
          1
        ),
        0
      )
      FROM ended_events ee
      LEFT JOIN attendance_by_event ab
        ON ab.event_id = ee.id
    ),
    'event_performance', (
      SELECT coalesce(
        json_agg(
          json_build_object(
            'event_name', se.title,
            'club_name', se.club_name,
            'registrations', se.registrations,
            'attendances', coalesce(ab.attendances, 0)
          )
          ORDER BY se.registrations DESC
        ),
        '[]'::json
      )
      FROM scoped_events se
      LEFT JOIN attendance_by_event ab
        ON ab.event_id = se.id
    )
  ) INTO result;

  RETURN result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_analytics_summary(UUID) TO authenticated;
