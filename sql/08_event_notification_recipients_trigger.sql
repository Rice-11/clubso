-- CLUBSO Notification Automation
-- Event delay/cancel notification -> auto fan-out recipients
--
-- This DB trigger removes the need to manually loop over attendees from Flutter.
-- When a notification row is inserted for an event delay/cancel, PostgreSQL
-- automatically creates notification_recipient rows for all relevant attendees.

CREATE OR REPLACE FUNCTION public.insert_event_notification_recipients()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Only process event delay/cancel notifications.
  IF NEW.reference_type IS DISTINCT FROM 'event'
     OR NEW.reference_id IS NULL
     OR NEW.type::text NOT IN ('event_delayed', 'event_cancelled') THEN
    RETURN NEW;
  END IF;

  INSERT INTO public.notification_recipient (notification_id, profile_id, is_read)
  SELECT
    NEW.id,
    er.profile_id,
    FALSE
  FROM public.event_registrations er
  WHERE er.event_id = NEW.reference_id
    AND er.profile_id IS NOT NULL
    AND er.status IN ('registered', 'waitlisted', 'attended')
  GROUP BY er.profile_id
  ON CONFLICT DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notification_insert_event_recipients
ON public.notification;

CREATE TRIGGER trg_notification_insert_event_recipients
AFTER INSERT ON public.notification
FOR EACH ROW
EXECUTE FUNCTION public.insert_event_notification_recipients();

GRANT EXECUTE ON FUNCTION public.insert_event_notification_recipients()
TO authenticated, service_role;
