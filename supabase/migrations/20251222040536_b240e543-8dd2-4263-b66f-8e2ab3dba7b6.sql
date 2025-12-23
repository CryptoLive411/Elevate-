-- Create table for athlete parent link codes
CREATE TABLE public.athlete_parent_link_codes (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  code VARCHAR(6) NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  expires_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT (now() + interval '24 hours'),
  used_at TIMESTAMP WITH TIME ZONE,
  used_by UUID REFERENCES auth.users(id),
  UNIQUE(code)
);

-- Enable RLS
ALTER TABLE public.athlete_parent_link_codes ENABLE ROW LEVEL SECURITY;

-- Athletes can view and create their own codes
CREATE POLICY "Athletes can view their own codes"
ON public.athlete_parent_link_codes
FOR SELECT
USING (auth.uid() = athlete_id);

CREATE POLICY "Athletes can create their own codes"
ON public.athlete_parent_link_codes
FOR INSERT
WITH CHECK (auth.uid() = athlete_id);

CREATE POLICY "Athletes can delete their own codes"
ON public.athlete_parent_link_codes
FOR DELETE
USING (auth.uid() = athlete_id);

-- Parents can view codes to validate them (but only unexpired, unused ones)
CREATE POLICY "Anyone can view valid codes for validation"
ON public.athlete_parent_link_codes
FOR SELECT
USING (expires_at > now() AND used_at IS NULL);

-- Create function to generate and validate link codes
CREATE OR REPLACE FUNCTION public.generate_parent_link_code(p_athlete_id UUID)
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  new_code TEXT;
  chars TEXT := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  i INTEGER;
BEGIN
  -- Delete any existing unused codes for this athlete
  DELETE FROM athlete_parent_link_codes 
  WHERE athlete_id = p_athlete_id AND used_at IS NULL;
  
  -- Generate a random 6-character code
  new_code := '';
  FOR i IN 1..6 LOOP
    new_code := new_code || substr(chars, floor(random() * length(chars) + 1)::int, 1);
  END LOOP;
  
  -- Insert the new code
  INSERT INTO athlete_parent_link_codes (athlete_id, code)
  VALUES (p_athlete_id, new_code);
  
  RETURN new_code;
END;
$$;

-- Create function to use a link code (called by parent)
CREATE OR REPLACE FUNCTION public.use_parent_link_code(p_code TEXT, p_relationship TEXT DEFAULT 'parent')
RETURNS TABLE(success BOOLEAN, athlete_id UUID, athlete_name TEXT, error_message TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  code_record RECORD;
  parent_id UUID;
  athlete_profile RECORD;
BEGIN
  parent_id := auth.uid();
  
  IF parent_id IS NULL THEN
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
  SELECT id, full_name INTO athlete_profile
  FROM profiles
  WHERE id = code_record.athlete_id;
  
  -- Check if already linked
  IF EXISTS (
    SELECT 1 FROM parent_athlete_link_requests
    WHERE parent_id = use_parent_link_code.parent_id
      AND athlete_id = code_record.athlete_id
      AND status = 'accepted'
  ) THEN
    RETURN QUERY SELECT false, NULL::UUID, NULL::TEXT, 'Already linked to this athlete'::TEXT;
    RETURN;
  END IF;
  
  -- Mark code as used
  UPDATE athlete_parent_link_codes
  SET used_at = now(), used_by = parent_id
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
    parent_id,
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

-- Add index for code lookups
CREATE INDEX idx_athlete_link_codes_code ON public.athlete_parent_link_codes(code);
CREATE INDEX idx_athlete_link_codes_athlete ON public.athlete_parent_link_codes(athlete_id);