-- Fix the use_parent_link_code function - parent_id variable conflicts with column name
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
  
  -- Get athlete profile
  SELECT p.id, p.full_name INTO athlete_profile
  FROM profiles p
  WHERE p.id = code_record.athlete_id;
  
  -- Check if already linked
  IF EXISTS (
    SELECT 1 FROM parent_athlete_link_requests r
    WHERE r.parent_id = v_parent_id
      AND r.athlete_id = code_record.athlete_id
      AND r.status = 'accepted'
  ) THEN
    RETURN QUERY SELECT false, NULL::UUID, NULL::TEXT, 'Already linked to this athlete'::TEXT;
    RETURN;
  END IF;
  
  -- Mark code as used
  UPDATE athlete_parent_link_codes
  SET used_at = now(), used_by = v_parent_id
  WHERE id = code_record.id;
  
  -- Create accepted link request (auto-approved since athlete generated the code)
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