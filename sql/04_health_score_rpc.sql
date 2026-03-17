-- ═══════════════════════════════════════════════════════════════
-- CLUBSO Health Score RPC — v2 (fixed ambiguous column)
-- calculate_all_club_health(p_uni_id UUID)
--
-- Migrates the Tier-2 HealthScoreEngine Dart logic to PostgreSQL.
--
-- Algorithm mirrors HealthScoreEngine exactly:
--   Recency     (30%) = min(events_last_30d / 4, 1) × 100
--   Engagement  (40%) = min(member_count / 200, 1) × 100
--   Consistency (30%) = distinct_active_months / 6 × 100
--   Score = recency×0.30 + engagement×0.40 + consistency×0.30
--
-- p_uni_id: accepted for future multi-tenancy; currently unused.
-- ═══════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.calculate_all_club_health(
  p_uni_id UUID DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
AS $$
DECLARE
  semester_start  TIMESTAMPTZ := now() - INTERVAL '6 months';
  thirty_days_ago TIMESTAMPTZ := now() - INTERVAL '30 days';
  result          jsonb;
BEGIN
  WITH raw_scores AS (
    SELECT
      c.id   AS club_id,
      c.name AS club_name,

      -- Pillar 1: Recency (30%) — events in last 30 days, cap at 4
      LEAST(
        count(CASE WHEN e.start_time >= thirty_days_ago THEN 1 END)::numeric / 4.0,
        1.0
      ) * 100.0 AS recency_score,

      -- Pillar 2: Engagement (40%) — member count proxy, cap at 200
      LEAST(
        coalesce(c.member_count, 0)::numeric / 200.0,
        1.0
      ) * 100.0 AS engagement_score,

      -- Pillar 3: Consistency (30%) — distinct months with ≥1 event, over 6-month window
      LEAST(
        count(DISTINCT date_trunc('month', e.start_time))::numeric / 6.0,
        1.0
      ) * 100.0 AS consistency_score

    FROM public.club c
    LEFT JOIN public.event e
      ON  e.club_id  = c.id
      AND e.status   = 'approved'
      AND e.start_time >= semester_start
    GROUP BY c.id, c.name, c.member_count
  ),
  scored AS (
    SELECT
      club_id,
      club_name,
      recency_score,
      engagement_score,
      consistency_score,
      ROUND((
        recency_score     * 0.30
        + engagement_score  * 0.40
        + consistency_score * 0.30
      )::numeric, 2) AS score
    FROM raw_scores
  )
  SELECT coalesce(
    jsonb_agg(
      jsonb_build_object(
        'club_id',           s.club_id,
        'club_name',         s.club_name,
        'score',             s.score,
        'recency_score',     s.recency_score,
        'engagement_score',  s.engagement_score,
        'consistency_score', s.consistency_score,
        'status', CASE
          WHEN s.score >= 80 THEN 'Elite'
          WHEN s.score >= 60 THEN 'Active'
          WHEN s.score >= 35 THEN 'Stagnant'
          ELSE                    'At-Risk'
        END
      )
      ORDER BY s.score DESC
    ),
    '[]'::jsonb
  )
  INTO result
  FROM scored s;

  RETURN result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.calculate_all_club_health(UUID) TO anon, authenticated;
