-- ═══════════════════════════════════════════════════════════════
-- CLUBSO FR 3.2: Smart Event Approval with Auto-Denial Engine
-- Run this in the Supabase SQL Editor.
-- ═══════════════════════════════════════════════════════════════
--
-- approve_event_and_resolve_conflicts(p_event_id)
--
-- Called when an admin approves a pending event. Within a single
-- atomic transaction it:
--
--   1. Locks and approves the target event (status → 'approved').
--
--   2. Finds every OTHER pending event that requests the same
--      venue AND whose time window overlaps with the newly
--      approved event. Overlap condition:
--          start_A < end_B  AND  end_A > start_B
--
--      NOTE: CLUBSO physical room bookings use a fixed daily slot
--      (10:00–18:00), but multi-day events remain valid. The overlap
--      predicate below correctly handles both single-day and multi-day
--      intervals.
--
--   3. Rejects those conflicting events (status → 'rejected')
--      with a system-generated reason.
--
--   4. Inserts one audit_logs row per auto-rejected event so the
--      entire decision chain is permanently traceable (FR 1.3).
--
--   5. Returns a JSONB summary — { approved_event_id, auto_rejected_ids,
--      auto_rejected_count } — for the Flutter caller to consume.
--
-- SECURITY DEFINER: bypasses RLS so the function can write to
-- audit_logs even when called by a row-restricted service-role key.
-- ═══════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.approve_event_and_resolve_conflicts(
  p_event_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_venue_id       UUID;
  v_start_time     TIMESTAMPTZ;
  v_end_time       TIMESTAMPTZ;
  v_conflict_id    UUID;
  v_rejected_ids   UUID[] := ARRAY[]::UUID[];

  -- System-generated reason written to every auto-denied event's audit row.
  k_auto_reason CONSTANT TEXT :=
    'System Auto-Denial: Venue allocated to another approved event.';
BEGIN

  -- ── 1. Read + lock the target event ─────────────────────────────────────
  -- FOR UPDATE prevents a race condition where two admins simultaneously
  -- approve competing events for the same venue.

  SELECT venue_id, start_time, end_time
    INTO v_venue_id, v_start_time, v_end_time
    FROM public.event
   WHERE id = p_event_id
     FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'approve_event_and_resolve_conflicts: event % not found',
      p_event_id;
  END IF;

  -- ── 2. Approve the target event ──────────────────────────────────────────

  UPDATE public.event
     SET status = 'approved'
   WHERE id = p_event_id;

  -- ── 3. Auto-reject conflicting pending events ────────────────────────────
  -- Skip the scan entirely when no venue is assigned — there is nothing
  -- to conflict on.

  IF v_venue_id IS NOT NULL THEN

    FOR v_conflict_id IN
      SELECT id
        FROM public.event
       WHERE id        != p_event_id
         AND status     = 'pending_approval'
         AND venue_id   = v_venue_id
         AND start_time < v_end_time   -- overlap: start A < end B
         AND end_time   > v_start_time --          end A   > start B
    LOOP

      -- Reject the conflicting event.
      UPDATE public.event
         SET status = 'rejected'
       WHERE id = v_conflict_id;

      -- Write a system audit entry (no admin_id — this is an automated action).
      INSERT INTO public.audit_logs (
        admin_id,
        action_type,
        target_entity,
        description,
        metadata,
        created_at
      ) VALUES (
        NULL,
        'SYSTEM_AUTO_REJECTION',
        'event',
        'System Auto-Denial: Venue allocated to approved event ' || p_event_id::TEXT,
        jsonb_build_object(
          'auto_rejected_event_id', v_conflict_id,
          'approved_event_id',      p_event_id,
          'venue_id',               v_venue_id,
          'reason',                 k_auto_reason
        ),
        NOW()
      );

      v_rejected_ids := array_append(v_rejected_ids, v_conflict_id);

    END LOOP;

  END IF;

  -- ── 4. Return summary for Flutter-side audit enrichment ──────────────────

  RETURN jsonb_build_object(
    'approved_event_id',  p_event_id,
    'auto_rejected_ids',  to_jsonb(v_rejected_ids),
    'auto_rejected_count', coalesce(array_length(v_rejected_ids, 1), 0)
  );

END;
$$;

-- Grant execute to authenticated only — this function writes audit logs and
-- mutates event status; anonymous callers must never reach it.
GRANT EXECUTE ON FUNCTION public.approve_event_and_resolve_conflicts(UUID)
  TO authenticated;
