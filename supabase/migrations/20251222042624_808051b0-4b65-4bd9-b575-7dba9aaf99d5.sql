-- Fix use_parent_link_code to (1) prevent self-linking and (2) reactivate an existing inactive link
CREATE OR REPLACE FUNCTION public.use_parent_link_code(p_code TEXT, p_relationship TEXT DEFAULT 'parent')
RETURNS TABLE(success BOOLEAN, athlete_id UUID, athlete_name TEXT, error_message TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  code_record RECORD;
  v_parent_id UUID;
  athlete_profile RECORD;
BEGIN
  v_parent_id := auth.uid();

  IF v_parent_id IS NULL THEN
    RETURN QUERY SELECT false, NULL::UUID, NULL::TEXT, 'Not authenticated'::TEXT;
    RETURN;
  END IF;

  -- Find the code
  SELECT * INTO code_record
  FROM athlete_parent_link_codes
  WHERE code = UPPER(p_code)
    AND expires_at > now()
    AND used_at IS NULL;

  IF NOT FOUND THEN
    RETURN QUERY SELECT false, NULL::UUID, NULL::TEXT, 'Invalid or expired code'::TEXT;
    RETURN;
  END IF;

  -- Prevent linking a user to themselves
  IF code_record.athlete_id = v_parent_id THEN
    RETURN QUERY SELECT false, NULL::UUID, NULL::TEXT, 'You cannot link your own account. Please sign in as the parent account and try again.'::TEXT;
    RETURN;
  END IF;

  -- Get athlete profile
  SELECT p.id, p.full_name INTO athlete_profile
  FROM profiles p
  WHERE p.id = code_record.athlete_id;

  -- Mark code as used
  UPDATE athlete_parent_link_codes
  SET used_at = now(), used_by = v_parent_id
  WHERE id = code_record.id;

  -- Create or reactivate the parent-athlete link
  INSERT INTO parent_athlete_links (
    parent_user_id,
    athlete_user_id,
    relationship,
    status,
    linked_at
  )
  VALUES (
    v_parent_id,
    code_record.athlete_id,
    p_relationship,
    'active',
    now()
  )
  ON CONFLICT (parent_user_id, athlete_user_id)
  DO UPDATE SET
    status = 'active',
    relationship = EXCLUDED.relationship,
    linked_at = now();

  -- Track accepted link request as well
  INSERT INTO parent_athlete_link_requests (
    parent_id,
    athlete_id,
    athlete_email,
    relationship,
    status,
    responded_at
  )
  VALUES (
    v_parent_id,
    code_record.athlete_id,
    (SELECT email FROM auth.users WHERE id = code_record.athlete_id),
    p_relationship,
    'accepted',
    now()
  )
  ON CONFLICT DO NOTHING;

  RETURN QUERY SELECT true, code_record.athlete_id, athlete_profile.full_name, NULL::TEXT;
END;
$$;