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

GRANT EXECUTE ON FUNCTION public.get_dashboard_kpis(UUID) TO anon, authenticated;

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

GRANT EXECUTE ON FUNCTION public.get_monthly_engagement(int, UUID) TO anon, authenticated;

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
  semester_start timestamptz := now() - interval '6 months';
BEGIN
  SELECT json_build_object(
    'total_events', (
      SELECT count(*)::int FROM public.event e
      JOIN public.club c ON c.id = e.club_id
      WHERE e.status = 'approved' AND e.start_time >= semester_start
        AND (p_university_id IS NULL OR c.university_id = p_university_id)
    ),
    'total_registrations', (
      SELECT coalesce(sum(e.registered_count), 0)::int FROM public.event e
      JOIN public.club c ON c.id = e.club_id
      WHERE e.status = 'approved' AND e.start_time >= semester_start
        AND (p_university_id IS NULL OR c.university_id = p_university_id)
    ),
    'event_type_distribution', (
      SELECT coalesce(json_object_agg(
        coalesce(event_type, 'General'), cnt
      ), '{}'::json)
      FROM (
        SELECT e.event_type, count(*)::int as cnt
        FROM public.event e
        JOIN public.club c ON c.id = e.club_id
        WHERE e.status = 'approved' AND e.start_time >= semester_start
          AND (p_university_id IS NULL OR c.university_id = p_university_id)
        GROUP BY e.event_type
      ) sub
    ),
    'venue_utilization', (
      SELECT coalesce(json_agg(json_build_object('name', venue_name, 'count', cnt) ORDER BY cnt DESC), '[]'::json)
      FROM (
        SELECT v.name as venue_name, count(*)::int as cnt
        FROM public.event e
        JOIN public.club c ON c.id = e.club_id
        JOIN public.venues v ON v.id = e.venue_id
        WHERE e.status = 'approved'
          AND e.start_time >= semester_start
          AND e.venue_id IS NOT NULL
          AND (p_university_id IS NULL OR c.university_id = p_university_id)
        GROUP BY v.name
        ORDER BY cnt DESC
      ) sub
    ),
    'monthly_events', (
      SELECT coalesce(json_agg(json_build_object('label', month_label, 'count', cnt) ORDER BY month_ts), '[]'::json)
      FROM (
        SELECT
          to_char(date_trunc('month', e.start_time), 'Mon') as month_label,
          date_trunc('month', e.start_time) as month_ts,
          count(*)::int as cnt
        FROM public.event e
        JOIN public.club c ON c.id = e.club_id
        WHERE e.status = 'approved' AND e.start_time >= semester_start
          AND (p_university_id IS NULL OR c.university_id = p_university_id)
        GROUP BY date_trunc('month', e.start_time)
        ORDER BY date_trunc('month', e.start_time)
      ) sub
    ),
    'total_student_hours', (
      SELECT coalesce(round(sum(
        e.registered_count * EXTRACT(EPOCH FROM (e.end_time - e.start_time)) / 3600.0
      )::numeric, 1), 0)
      FROM public.event e
      JOIN public.club c ON c.id = e.club_id
      WHERE e.status = 'approved'
        AND e.start_time >= semester_start
        AND e.end_time IS NOT NULL
        AND (p_university_id IS NULL OR c.university_id = p_university_id)
    ),
    'event_performance', (
      SELECT coalesce(json_agg(json_build_object(
        'event_name', e.title,
        'club_name', c.name,
        'registrations', coalesce(e.registered_count, 0),
        'attendances', coalesce(e.registered_count, 0)
      ) ORDER BY coalesce(e.registered_count, 0) DESC), '[]'::json)
      FROM public.event e
      LEFT JOIN public.club c ON c.id = e.club_id
      WHERE e.status = 'approved' AND e.start_time >= semester_start
        AND (p_university_id IS NULL OR c.university_id = p_university_id)
    )
  ) INTO result;

  RETURN result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_analytics_summary(UUID) TO anon, authenticated;
