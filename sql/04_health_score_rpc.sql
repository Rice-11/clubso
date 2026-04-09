-- ═══════════════════════════════════════════════════════════════
-- CLUBSO Health Score RPC — v4 (semester carry-forward model)
-- calculate_all_club_health(p_uni_id UUID)
--
-- Admin-facing model:
--   - official score  = previous completed semester (stable governance tier)
--   - current score   = ongoing semester progress (provisional)
--   - delta score     = current - previous
--
-- Semester assumptions:
--   - Semester length is 14 weeks.
--   - Semesters are bucketed on a fixed anchor timeline so values do not
--     slide daily. Anchor can be adjusted centrally if needed.
--
-- Pillar targets:
--   Events (40%)   : target 3 events / semester
--   Members (40%)  : target 40 active members overall (non-windowed)
--   Posts (20%)    : target 10 posts / semester
--
-- Score formula:
--   score = events×0.40 + members×0.40 + posts×0.20
--
-- Tiers (unchanged):
--   Healthy  ≥ 60
--   At Risk  30–59
--   Ghost    < 30
--
-- p_uni_id: filters results to a single university (multi-tenancy).
--           Pass NULL to return scores for all universities (super-admin use).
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
  now_ts               TIMESTAMPTZ := now();
  semester_anchor      TIMESTAMPTZ := '2025-01-06 00:00:00+00';
  semester_duration    INTERVAL    := INTERVAL '14 weeks';
  semester_index       BIGINT;
  current_sem_start    TIMESTAMPTZ;
  current_sem_end      TIMESTAMPTZ;
  previous_sem_start   TIMESTAMPTZ;
  previous_sem_end     TIMESTAMPTZ;
  events_target        NUMERIC := 3.0;
  members_target       NUMERIC := 40.0;
  posts_target         NUMERIC := 10.0;
  trend_threshold      NUMERIC := 3.0;
  result               jsonb;
BEGIN
  -- Fixed semester buckets (avoids daily-shifting windows).
  semester_index := floor(
    EXTRACT(EPOCH FROM (now_ts - semester_anchor))
    / EXTRACT(EPOCH FROM semester_duration)
  )::bigint;

  current_sem_start := semester_anchor + (semester_index * semester_duration);
  current_sem_end   := current_sem_start + semester_duration;
  previous_sem_start := current_sem_start - semester_duration;
  previous_sem_end   := current_sem_start;

  WITH clubs AS (
    SELECT
      c.id,
      c.name,
      c.university_id,
      COALESCE(c.member_count, 0) AS fallback_member_count
    FROM public.club c
    WHERE (p_uni_id IS NULL OR c.university_id = p_uni_id)
  ),
  member_counts AS (
    SELECT
      c.id AS club_id,
      COALESCE(mc.active_members, c.fallback_member_count, 0)::int AS total_members
    FROM clubs c
    LEFT JOIN (
      SELECT
        cm.club_id,
        count(*)::int AS active_members
      FROM public.club_memberships cm
      WHERE cm.status = 'active'
      GROUP BY cm.club_id
    ) mc
      ON mc.club_id = c.id
  ),
  event_counts AS (
    SELECT
      e.club_id,
      count(*) FILTER (
        WHERE e.start_time >= previous_sem_start
          AND e.start_time < previous_sem_end
      )::int AS previous_events,
      count(*) FILTER (
        WHERE e.start_time >= current_sem_start
          AND e.start_time < now_ts
      )::int AS current_events,
      count(*)::int AS total_events
    FROM public.event e
    JOIN clubs c
      ON c.id = e.club_id
    WHERE e.status IN ('approved', 'published', 'completed')
    GROUP BY e.club_id
  ),
  post_counts AS (
    SELECT
      p.club_id,
      count(*) FILTER (
        WHERE p.created_at >= previous_sem_start
          AND p.created_at < previous_sem_end
      )::int AS previous_posts,
      count(*) FILTER (
        WHERE p.created_at >= current_sem_start
          AND p.created_at < now_ts
      )::int AS current_posts
    FROM public.posts p
    JOIN clubs c
      ON c.id = p.club_id
    WHERE p.created_at >= previous_sem_start
      AND p.created_at < now_ts
    GROUP BY p.club_id
  ),
  raw_scores AS (
    SELECT
      c.id AS club_id,
      c.name AS club_name,
      COALESCE(ec.current_events, 0) AS current_events,
      COALESCE(ec.previous_events, 0) AS previous_events,
      COALESCE(ec.total_events, 0) AS total_events,
      COALESCE(pc.current_posts, 0) AS current_posts,
      COALESCE(pc.previous_posts, 0) AS previous_posts,
      COALESCE(mc.total_members, 0) AS total_members,

      -- ── Current semester pillar scores (provisional) ─────────────────────
      LEAST(
        COALESCE(ec.current_events, 0)::numeric / events_target,
        1.0
      ) * 100.0 AS events_score_current,

      CASE
        WHEN COALESCE(mc.total_members, 0) = 0 THEN 0.0
        ELSE LEAST(
          COALESCE(mc.total_members, 0)::numeric / members_target,
          1.0
        ) * 100.0
      END AS members_score_current,

      LEAST(
        COALESCE(pc.current_posts, 0)::numeric / posts_target,
        1.0
      ) * 100.0 AS posts_score_current,

      -- ── Previous semester pillar scores (official baseline) ──────────────
      LEAST(
        COALESCE(ec.previous_events, 0)::numeric / events_target,
        1.0
      ) * 100.0 AS events_score_previous,

      CASE
        WHEN COALESCE(mc.total_members, 0) = 0 THEN 0.0
        ELSE LEAST(
          COALESCE(mc.total_members, 0)::numeric / members_target,
          1.0
        ) * 100.0
      END AS members_score_previous,

      LEAST(
        COALESCE(pc.previous_posts, 0)::numeric / posts_target,
        1.0
      ) * 100.0 AS posts_score_previous

    FROM clubs c
    LEFT JOIN member_counts mc
      ON mc.club_id = c.id
    LEFT JOIN event_counts ec
      ON ec.club_id = c.id
    LEFT JOIN post_counts pc
      ON pc.club_id = c.id
  ),
  scored AS (
    SELECT
      club_id,
      club_name,
      current_events,
      previous_events,
      total_events,
      current_posts,
      previous_posts,
      total_members,
      events_score_current,
      members_score_current,
      posts_score_current,
      events_score_previous,
      members_score_previous,
      posts_score_previous,
      ROUND((
        events_score_current  * 0.40
        + members_score_current * 0.40
        + posts_score_current   * 0.20
      )::numeric, 2) AS current_score,
      ROUND((
        events_score_previous  * 0.40
        + members_score_previous * 0.40
        + posts_score_previous   * 0.20
      )::numeric, 2) AS previous_score
    FROM raw_scores
  ),
  final_scores AS (
    SELECT
      s.*,
      -- Carry-forward governance score: previous completed semester.
      s.previous_score AS official_score,
      ROUND((s.current_score - s.previous_score)::numeric, 2) AS delta_score
    FROM scored s
  )
  SELECT coalesce(
    jsonb_agg(
      jsonb_build_object(
        'club_id',              s.club_id,
        'club_name',            s.club_name,
        'score',                s.official_score,
        'previous_score',       s.previous_score,
        'current_score',        s.current_score,
        'score_delta',          s.delta_score,
        'events_score',         s.events_score_current,
        'members_score',        s.members_score_current,
        'posts_score',          s.posts_score_current,
        'events_count_current', s.current_events,
        'events_count_previous', s.previous_events,
        'events_count_total',   s.total_events,
        'posts_count_current',  s.current_posts,
        'posts_count_previous', s.previous_posts,
        'members_count',        s.total_members,
        'trend', CASE
          WHEN s.delta_score > trend_threshold THEN 'up'
          WHEN s.delta_score < -trend_threshold THEN 'down'
          ELSE 'stable'
        END,
        'status', CASE
          WHEN s.official_score >= 60 THEN 'Healthy'
          WHEN s.official_score >= 30 THEN 'At Risk'
          ELSE                             'Ghost'
        END
      )
      ORDER BY s.official_score DESC, s.current_score DESC
    ),
    '[]'::jsonb
  )
  INTO result
  FROM final_scores s;

  RETURN result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.calculate_all_club_health(UUID) TO authenticated;
