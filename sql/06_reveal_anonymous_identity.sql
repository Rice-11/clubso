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
--   1. Checks the 'event' table           (column: created_by_id)
--   2. Falls back to the 'posts' table    (column: posts_by_id)
--   3. Resolves profile details (full_name, email).
--   4. Attempts to resolve the student matric number from the
--      'student' table via profile_id FK  (column: student_id_number)
--      (best-effort / nullable).
--
-- SECURITY DEFINER: bypasses RLS so the function can read profile
-- and student data regardless of row-level policies.
--
-- AUDIT TRAIL: This function writes to audit_logs atomically
-- before returning. The reveal and its audit record are committed
-- in the same transaction — there is no code path where an identity
-- is de-anonymised without a permanent trace.
-- ═══════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.reveal_anonymous_identity(
  p_entity_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_caller_role      TEXT;
  v_admin_profile_id UUID;
  v_creator_id       UUID;
  v_full_name        TEXT;
  v_email            TEXT;
  v_student_id       TEXT;
  v_source_table     TEXT;
BEGIN

  -- ── 0. Enforce Super Admin caller ─────────────────────────────────────────
  -- SECURITY DEFINER bypasses RLS, so we enforce the role constraint manually.
  -- Any authenticated non-super_admin calling this function is rejected.
  SELECT role, id
    INTO v_caller_role, v_admin_profile_id
    FROM public.profile
   WHERE user_id = auth.uid()
   LIMIT 1;

  IF v_caller_role IS DISTINCT FROM 'super_admin' THEN
    RAISE EXCEPTION
      'reveal_anonymous_identity: caller must have role super_admin (got %)',
      COALESCE(v_caller_role, 'unauthenticated');
  END IF;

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
  -- NOTE: the author column in 'posts' is 'posts_by_id', NOT 'created_by_id'.
  IF v_creator_id IS NULL THEN
    SELECT posts_by_id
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
  -- NOTE: the matric column in 'student' is 'student_id_number', NOT 'student_id'.
  SELECT student_id_number
    INTO v_student_id
    FROM public.student
   WHERE profile_id = v_creator_id
   LIMIT 1;

  -- ── 5. Write atomic audit log ─────────────────────────────────────────────
  -- Committed in the same transaction as the RETURN below.
  -- admin_id is NULL only if the profile lookup above failed unexpectedly.
  INSERT INTO public.audit_logs (
    admin_id,
    action_type,
    target_entity,
    description,
    metadata,
    created_at
  ) VALUES (
    v_admin_profile_id,
    'IDENTITY_REVEAL',
    COALESCE(v_source_table, 'unknown'),
    'Admin de-anonymized author of ' || COALESCE(v_source_table, 'unknown') ||
      ' "' || p_entity_id::TEXT || '". Identity resolved to: ' ||
      COALESCE(v_full_name, 'Unknown') || ' (' || COALESCE(v_email, 'Unknown') || ').',
    jsonb_build_object(
      'entity_id',           p_entity_id,
      'source_table',        COALESCE(v_source_table, 'unknown'),
      'creator_id',          v_creator_id,
      'revealed_name',       COALESCE(v_full_name,  'Unknown'),
      'revealed_email',      COALESCE(v_email,      'Unknown'),
      'revealed_student_id', COALESCE(v_student_id, 'N/A')
    ),
    NOW()
  );

  -- ── 6. Return structured result ───────────────────────────────────────────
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
