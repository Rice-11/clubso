-- Admin notifications access control
-- Fixes dashboard notification fetch failures for authenticated admins.

ALTER TABLE public.admin_notifications ENABLE ROW LEVEL SECURITY;

GRANT SELECT, INSERT, UPDATE, DELETE
ON TABLE public.admin_notifications
TO authenticated;

DROP POLICY IF EXISTS admin_notifications_select_scoped
ON public.admin_notifications;

CREATE POLICY admin_notifications_select_scoped
ON public.admin_notifications
FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.admin_user au
    JOIN public.profile p ON p.id = au.profile_id
    WHERE p.user_id = auth.uid()
      AND au.university_id = admin_notifications.university_id
      AND (
        admin_notifications.admin_id IS NULL
        OR admin_notifications.admin_id = au.profile_id
      )
  )
);

DROP POLICY IF EXISTS admin_notifications_insert_scoped
ON public.admin_notifications;

CREATE POLICY admin_notifications_insert_scoped
ON public.admin_notifications
FOR INSERT
TO authenticated
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM public.admin_user au
    JOIN public.profile p ON p.id = au.profile_id
    WHERE p.user_id = auth.uid()
      AND au.university_id = admin_notifications.university_id
      AND (
        admin_notifications.admin_id IS NULL
        OR admin_notifications.admin_id = au.profile_id
      )
  )
);

DROP POLICY IF EXISTS admin_notifications_update_scoped
ON public.admin_notifications;

CREATE POLICY admin_notifications_update_scoped
ON public.admin_notifications
FOR UPDATE
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.admin_user au
    JOIN public.profile p ON p.id = au.profile_id
    WHERE p.user_id = auth.uid()
      AND au.university_id = admin_notifications.university_id
      AND (
        admin_notifications.admin_id IS NULL
        OR admin_notifications.admin_id = au.profile_id
      )
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM public.admin_user au
    JOIN public.profile p ON p.id = au.profile_id
    WHERE p.user_id = auth.uid()
      AND au.university_id = admin_notifications.university_id
      AND (
        admin_notifications.admin_id IS NULL
        OR admin_notifications.admin_id = au.profile_id
      )
  )
);

DROP POLICY IF EXISTS admin_notifications_delete_scoped
ON public.admin_notifications;

CREATE POLICY admin_notifications_delete_scoped
ON public.admin_notifications
FOR DELETE
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.admin_user au
    JOIN public.profile p ON p.id = au.profile_id
    WHERE p.user_id = auth.uid()
      AND au.university_id = admin_notifications.university_id
      AND (
        admin_notifications.admin_id IS NULL
        OR admin_notifications.admin_id = au.profile_id
      )
  )
);
