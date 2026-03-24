-- ═══════════════════════════════════════════════════════════════
-- CLUBSO Health Score RPC — v3 (FR 2.2 spec-compliant)
-- calculate_all_club_health(p_uni_id UUID)
--
-- Algorithm (spec FR 2.2 — three pillars):
--
--   Events (40%)
--     = LEAST(approved_events_this_semester / 12, 1) × 100
--     Cap: 12 events/semester ≈ 2/month — a healthy benchmark.
--
--   Active Members (40%)
--     = LEAST(distinct_attendees / GREATEST(member_count, 1), 1) × 100
--     Active = members who attended ≥1 event this semester.
--
--   Posts (20%)
--     = LEAST(posts_this_semester / 24, 1) × 100
--     Cap: 24 posts/semester ≈ 4/month.
--
--   Score = events×0.40 + members×0.40 + posts×0.20
--
-- Tiers (NFR-6):
--   Healthy  ≥ 60
--   At Risk  30–59
--   Ghost    < 30  (triggers FR 2.3 ghost-club detection)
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
  semester_start TIMESTAMPTZ := now() - INTERVAL '6 months';
  result         jsonb;
BEGIN
  WITH raw_scores AS (
    SELECT
      c.id   AS club_id,
      c.name AS club_name,

      -- ── Pillar 1: Events (40%) ──────────────────────────────
      -- Count of approved/completed/published events in the semester window.
      -- Capped at 12 (2 events/month) for a perfect score.
      LEAST(
        count(DISTINCT e.id)::numeric / 12.0,
        1.0
      ) * 100.0 AS events_score,

      -- ── Pillar 2: Active Members (40%) ──────────────────────
      -- Distinct members who attended at least one event this semester,
      -- expressed as a ratio of total club members.
      -- Returns 0 when the club has no registered members yet.
      CASE
        WHEN COALESCE(c.member_count, 0) = 0 THEN 0.0
        ELSE LEAST(
          count(DISTINCT er.profile_id)::numeric
            / GREATEST(c.member_count, 1)::numeric,
          1.0
        ) * 100.0
      END AS members_score,

      -- ── Pillar 3: Posts (20%) ────────────────────────────────
      -- Posts published by the club in the semester window.
      -- Capped at 24 (4 posts/month) for a perfect score.
      LEAST(
        COALESCE(
          (
            SELECT count(*)
            FROM   public.posts p
            WHERE  p.club_id    = c.id
              AND  p.created_at >= semester_start
          ),
          0
        )::numeric / 24.0,
        1.0
      ) * 100.0 AS posts_score

    FROM public.club c

    -- Join approved/completed events in the semester window
    LEFT JOIN public.event e
      ON  e.club_id    = c.id
      AND e.status     IN ('approved', 'published', 'completed')
      AND e.start_time >= semester_start

    -- Join attendees for those events (active-member proxy)
    -- Table name: event_registrations (plural), not event_registration.
    LEFT JOIN public.event_registrations er
      ON  er.event_id = e.id
      AND er.status   = 'attended'

    -- Multi-tenancy filter: must come AFTER all JOINs in SQL clause order.
    WHERE (p_uni_id IS NULL OR c.university_id = p_uni_id)

    GROUP BY c.id, c.name, c.member_count
  ),
  scored AS (
    SELECT
      club_id,
      club_name,
      events_score,
      members_score,
      posts_score,
      ROUND((
        events_score  * 0.40
        + members_score * 0.40
        + posts_score   * 0.20
      )::numeric, 2) AS score
    FROM raw_scores
  )
  SELECT coalesce(
    jsonb_agg(
      jsonb_build_object(
        'club_id',       s.club_id,
        'club_name',     s.club_name,
        'score',         s.score,
        'events_score',  s.events_score,
        'members_score', s.members_score,
        'posts_score',   s.posts_score,
        'status', CASE
          WHEN s.score >= 60 THEN 'Healthy'
          WHEN s.score >= 30 THEN 'At Risk'
          ELSE                    'Ghost'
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
