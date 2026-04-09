-- ═══════════════════════════════════════════════════════════════
-- Keep club.member_count in sync with active club_memberships rows
-- ═══════════════════════════════════════════════════════════════

-- Recompute a single club's active member count.
CREATE OR REPLACE FUNCTION public.refresh_club_member_count(p_club_id UUID)
RETURNS void
LANGUAGE sql
AS $$
  UPDATE public.club c
     SET member_count = (
       SELECT count(*)::int
       FROM public.club_memberships cm
       WHERE cm.club_id = p_club_id
         AND cm.status = 'active'
     )
   WHERE c.id = p_club_id;
$$;

-- Trigger wrapper that refreshes affected club(s) after membership mutations.
CREATE OR REPLACE FUNCTION public.trg_sync_club_member_count()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    PERFORM public.refresh_club_member_count(OLD.club_id);
    RETURN OLD;
  END IF;

  PERFORM public.refresh_club_member_count(NEW.club_id);

  IF TG_OP = 'UPDATE' AND OLD.club_id IS DISTINCT FROM NEW.club_id THEN
    PERFORM public.refresh_club_member_count(OLD.club_id);
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_club_memberships_sync_member_count
ON public.club_memberships;

CREATE TRIGGER trg_club_memberships_sync_member_count
AFTER INSERT OR UPDATE OF club_id, status OR DELETE
ON public.club_memberships
FOR EACH ROW
EXECUTE FUNCTION public.trg_sync_club_member_count();

-- One-time backfill for existing rows.
UPDATE public.club c
SET member_count = COALESCE(src.active_members, 0)
FROM (
  SELECT
    c2.id AS club_id,
    count(cm.id) FILTER (WHERE cm.status = 'active')::int AS active_members
  FROM public.club c2
  LEFT JOIN public.club_memberships cm
    ON cm.club_id = c2.id
  GROUP BY c2.id
) src
WHERE src.club_id = c.id;
