-- ═══════════════════════════════════════════════════════════════
-- CLUBSO: God Mode — Anonymous Identity Reveal
-- Run this in the Supabase SQL Editor.
-- ═══════════════════════════════════════════════════════════════
--
-- reveal_anonymous_identity(p_entity_id UUID)
--
-- Called by Super Admins to de-anonymize the author of any post
-- or event record. Returns the full student profile so the admin
-- can investigate content or initiate a disciplinary process.
--
-- Lookup order:
--   1. Checks the 'event' table.
--   2. Falls back to the 'posts' table.
--   3. Resolves profile details (full_name, email).
--   4. Attempts to resolve the student matric number from the
--      'student' table via profile_id FK (best-effort / nullable).
--
-- SECURITY DEFINER: bypasses RLS so the function can read profile
-- and student data regardless of row-level policies.
--
-- AUDIT TRAIL: This function intentionally does NOT write to
-- audit_logs — that is handled by the Flutter IdentityRevealService
-- BEFORE the result is returned to the caller. Separating concerns
-- ensures the audit record exists even if parsing fails.
-- ═══════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.reveal_anonymous_identity(
  p_entity_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_creator_id   UUID;
  v_full_name    TEXT;
  v_email        TEXT;
  v_student_id   TEXT;
  v_source_table TEXT;
BEGIN

  -- ── 1. Resolve creator from 'event' table ─────────────────────────────────
  SELECT created_by_id
    INTO v_creator_id
    FROM public.event
   WHERE id = p_entity_id
   LIMIT 1;

  IF v_creator_id IS NOT NULL THEN
    v_source_table := 'event';
  END IF;

  -- ── 2. Fallback to 'posts' table ──────────────────────────────────────────
  IF v_creator_id IS NULL THEN
    SELECT created_by_id
      INTO v_creator_id
      FROM public.posts
     WHERE id = p_entity_id
     LIMIT 1;

    IF v_creator_id IS NOT NULL THEN
      v_source_table := 'posts';
    END IF;
  END IF;

  IF v_creator_id IS NULL THEN
    RAISE EXCEPTION
      'reveal_anonymous_identity: entity % not found in event or posts',
      p_entity_id;
  END IF;

  -- ── 3. Resolve profile details ────────────────────────────────────────────
  SELECT full_name, email
    INTO v_full_name, v_email
    FROM public.profile
   WHERE id = v_creator_id;

  -- ── 4. Resolve student matric number (best-effort) ────────────────────────
  -- Assumes student.profile_id is the FK to profile.id.
  -- Adjust column name if your schema uses a different FK column.
  SELECT student_id
    INTO v_student_id
    FROM public.student
   WHERE profile_id = v_creator_id
   LIMIT 1;

  -- ── 5. Return structured result ───────────────────────────────────────────
  RETURN jsonb_build_object(
    'entity_id',    p_entity_id,
    'source_table', COALESCE(v_source_table, 'unknown'),
    'creator_id',   v_creator_id,
    'full_name',    COALESCE(v_full_name,  'Unknown'),
    'email',        COALESCE(v_email,      'Unknown'),
    'student_id',   COALESCE(v_student_id, 'N/A')
  );

END;
$$;

-- Grant to authenticated only (not anon) — this is a privileged operation.
GRANT EXECUTE ON FUNCTION public.reveal_anonymous_identity(UUID)
  TO authenticated;
