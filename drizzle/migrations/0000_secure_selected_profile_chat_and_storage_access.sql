CREATE OR REPLACE FUNCTION public.get_public_profiles(
  p_user_ids uuid[] DEFAULT NULL,
  p_search text DEFAULT NULL,
  p_limit integer DEFAULT 100
)
RETURNS TABLE (
  user_id uuid,
  full_name text,
  display_id text,
  avatar_url text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $function$
DECLARE
  v_search text := NULLIF(left(btrim(p_search), 80), '');
  v_limit integer := LEAST(GREATEST(COALESCE(p_limit, 100), 1), 200);
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF p_user_ids IS NULL AND (v_search IS NULL OR length(v_search) < 2) THEN
    RETURN;
  END IF;

  IF p_user_ids IS NOT NULL AND cardinality(p_user_ids) > 200 THEN
    RAISE EXCEPTION 'Too many profiles requested';
  END IF;

  RETURN QUERY
  SELECT p.user_id, p.full_name, p.display_id, p.avatar_url
  FROM public.profiles AS p
  WHERE (p_user_ids IS NULL OR p.user_id = ANY(p_user_ids))
    AND (
      v_search IS NULL
      OR p.full_name ILIKE '%' || v_search || '%'
      OR p.display_id ILIKE '%' || v_search || '%'
    )
  ORDER BY p.full_name NULLS LAST, p.user_id
  LIMIT v_limit;
END;
$function$;

REVOKE ALL ON FUNCTION public.get_public_profiles(uuid[], text, integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_public_profiles(uuid[], text, integer) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_public_profiles(uuid[], text, integer) TO authenticated;

DROP POLICY IF EXISTS "Authenticated users can view profiles for display" ON public.profiles;
CREATE POLICY "Users and admins can view profiles"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (
    auth.uid() = user_id
    OR public.has_role(auth.uid(), 'admin'::public.app_role)
  );

CREATE OR REPLACE FUNCTION public.can_view_room_members(p_room_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $function$
  SELECT auth.uid() IS NOT NULL AND (
    EXISTS (
      SELECT 1
      FROM public.chat_room_members AS m
      WHERE m.room_id = p_room_id
        AND m.user_id = auth.uid()
    )
    OR EXISTS (
      SELECT 1
      FROM public.chat_rooms AS r
      WHERE r.id = p_room_id
        AND r.created_by = auth.uid()
    )
  );
$function$;

REVOKE ALL ON FUNCTION public.can_view_room_members(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.can_view_room_members(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.can_view_room_members(uuid) TO authenticated;

DROP POLICY IF EXISTS "Members can view room members" ON public.chat_room_members;
CREATE POLICY "Members can view room members"
  ON public.chat_room_members
  FOR SELECT
  TO authenticated
  USING (
    user_id = auth.uid()
    OR public.can_view_room_members(room_id)
    OR public.has_role(auth.uid(), 'admin'::public.app_role)
  );

DROP POLICY IF EXISTS "Authenticated users can delete their uploads" ON storage.objects;
CREATE POLICY "Authenticated users can delete their uploads"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'admin-content'
    AND (
      owner_id = (SELECT auth.uid()::text)
      OR public.has_role(auth.uid(), 'admin'::public.app_role)
    )
  );

DROP POLICY IF EXISTS "Authenticated users can update their uploads" ON storage.objects;
CREATE POLICY "Authenticated users can update their uploads"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'admin-content'
    AND (
      owner_id = (SELECT auth.uid()::text)
      OR public.has_role(auth.uid(), 'admin'::public.app_role)
    )
  )
  WITH CHECK (
    bucket_id = 'admin-content'
    AND (
      owner_id = (SELECT auth.uid()::text)
      OR public.has_role(auth.uid(), 'admin'::public.app_role)
    )
  );