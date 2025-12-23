-- Academy Invites Table for Join Code System
CREATE TABLE IF NOT EXISTS public.academy_invites (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID NOT NULL REFERENCES public.academies(id) ON DELETE CASCADE,
  code VARCHAR(20) NOT NULL UNIQUE,
  expires_at TIMESTAMP WITH TIME ZONE,
  max_uses INTEGER DEFAULT NULL,
  uses_count INTEGER DEFAULT 0,
  created_by UUID NOT NULL,
  invite_type VARCHAR(20) NOT NULL DEFAULT 'athlete' CHECK (invite_type IN ('athlete', 'parent', 'staff')),
  metadata JSONB DEFAULT '{}',
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.academy_invites ENABLE ROW LEVEL SECURITY;

-- Policy: Academy admins/staff can manage invites
CREATE POLICY "Academy staff can manage invites"
ON public.academy_invites
FOR ALL
USING (
  EXISTS (
    SELECT 1 FROM public.academy_staff
    WHERE academy_staff.academy_id = academy_invites.academy_id
    AND academy_staff.user_id = auth.uid()
    AND academy_staff.status = 'active'
  )
  OR EXISTS (
    SELECT 1 FROM public.academies
    WHERE academies.id = academy_invites.academy_id
    AND academies.admin_user_id = auth.uid()
  )
);

-- Policy: Anyone can read active invites by code (for validation)
CREATE POLICY "Anyone can validate invite codes"
ON public.academy_invites
FOR SELECT
USING (is_active = true);

-- Index for fast code lookup
CREATE INDEX idx_academy_invites_code ON public.academy_invites(code) WHERE is_active = true;
CREATE INDEX idx_academy_invites_academy_id ON public.academy_invites(academy_id);

-- Add status column to academy_athletes if not exists for pending/active tracking
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'academy_athletes' AND column_name = 'invited_via'
  ) THEN
    ALTER TABLE public.academy_athletes ADD COLUMN invited_via UUID REFERENCES public.academy_invites(id);
  END IF;
  
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns  
    WHERE table_schema = 'public' AND table_name = 'academy_athletes' AND column_name = 'team_id'
  ) THEN
    ALTER TABLE public.academy_athletes ADD COLUMN team_id UUID REFERENCES public.academy_teams(id);
  END IF;
END $$;

-- RLS for academy_athletes: Athletes can read their own memberships
CREATE POLICY "Athletes can view their own academy memberships"
ON public.academy_athletes
FOR SELECT
USING (athlete_id = auth.uid());

-- RLS for academy_athletes: Athletes can insert their own membership (via valid invite)
CREATE POLICY "Athletes can join academies with valid invite"
ON public.academy_athletes
FOR INSERT
WITH CHECK (athlete_id = auth.uid());

-- Function to validate and use an invite code
CREATE OR REPLACE FUNCTION public.validate_academy_invite(invite_code TEXT)
RETURNS TABLE (
  academy_id UUID,
  academy_name TEXT,
  academy_logo TEXT,
  invite_type TEXT,
  is_valid BOOLEAN,
  error_message TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  invite_record RECORD;
BEGIN
  -- Find the invite
  SELECT ai.*, a.name as academy_name, a.logo_url
  INTO invite_record
  FROM academy_invites ai
  JOIN academies a ON a.id = ai.academy_id
  WHERE ai.code = invite_code AND ai.is_active = true;
  
  IF NOT FOUND THEN
    RETURN QUERY SELECT NULL::UUID, NULL::TEXT, NULL::TEXT, NULL::TEXT, false, 'Invalid invite code'::TEXT;
    RETURN;
  END IF;
  
  -- Check expiration
  IF invite_record.expires_at IS NOT NULL AND invite_record.expires_at < now() THEN
    RETURN QUERY SELECT NULL::UUID, NULL::TEXT, NULL::TEXT, NULL::TEXT, false, 'Invite code has expired'::TEXT;
    RETURN;
  END IF;
  
  -- Check max uses
  IF invite_record.max_uses IS NOT NULL AND invite_record.uses_count >= invite_record.max_uses THEN
    RETURN QUERY SELECT NULL::UUID, NULL::TEXT, NULL::TEXT, NULL::TEXT, false, 'Invite code has reached maximum uses'::TEXT;
    RETURN;
  END IF;
  
  -- Valid invite
  RETURN QUERY SELECT 
    invite_record.academy_id,
    invite_record.academy_name,
    invite_record.logo_url,
    invite_record.invite_type,
    true,
    NULL::TEXT;
END;
$$;

-- Function to join an academy using an invite code
CREATE OR REPLACE FUNCTION public.join_academy_with_invite(invite_code TEXT)
RETURNS TABLE (
  success BOOLEAN,
  academy_id UUID,
  error_message TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  invite_record RECORD;
  user_id UUID;
  existing_membership RECORD;
BEGIN
  user_id := auth.uid();
  
  IF user_id IS NULL THEN
    RETURN QUERY SELECT false, NULL::UUID, 'Not authenticated'::TEXT;
    RETURN;
  END IF;
  
  -- Find and validate the invite
  SELECT ai.*
  INTO invite_record
  FROM academy_invites ai
  WHERE ai.code = invite_code AND ai.is_active = true;
  
  IF NOT FOUND THEN
    RETURN QUERY SELECT false, NULL::UUID, 'Invalid invite code'::TEXT;
    RETURN;
  END IF;
  
  -- Check expiration
  IF invite_record.expires_at IS NOT NULL AND invite_record.expires_at < now() THEN
    RETURN QUERY SELECT false, NULL::UUID, 'Invite code has expired'::TEXT;
    RETURN;
  END IF;
  
  -- Check max uses
  IF invite_record.max_uses IS NOT NULL AND invite_record.uses_count >= invite_record.max_uses THEN
    RETURN QUERY SELECT false, NULL::UUID, 'Invite code has reached maximum uses'::TEXT;
    RETURN;
  END IF;
  
  -- Check if already a member
  SELECT * INTO existing_membership
  FROM academy_athletes
  WHERE athlete_id = user_id AND academy_id = invite_record.academy_id;
  
  IF FOUND THEN
    IF existing_membership.status = 'active' THEN
      RETURN QUERY SELECT false, NULL::UUID, 'Already a member of this academy'::TEXT;
      RETURN;
    ELSE
      -- Reactivate membership
      UPDATE academy_athletes SET status = 'active', invited_via = invite_record.id
      WHERE id = existing_membership.id;
    END IF;
  ELSE
    -- Create new membership
    INSERT INTO academy_athletes (academy_id, athlete_id, status, invited_via)
    VALUES (invite_record.academy_id, user_id, 'active', invite_record.id);
  END IF;
  
  -- Increment uses count
  UPDATE academy_invites SET uses_count = uses_count + 1
  WHERE id = invite_record.id;
  
  RETURN QUERY SELECT true, invite_record.academy_id, NULL::TEXT;
END;
$$;