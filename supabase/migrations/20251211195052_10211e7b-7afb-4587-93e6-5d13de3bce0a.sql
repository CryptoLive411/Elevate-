-- Create table for parent-athlete link requests
CREATE TABLE public.parent_athlete_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_user_id uuid NOT NULL,
  athlete_email text NOT NULL,
  athlete_user_id uuid,
  status text NOT NULL DEFAULT 'pending',
  created_at timestamp with time zone DEFAULT now(),
  responded_at timestamp with time zone,
  CONSTRAINT valid_status CHECK (status IN ('pending', 'approved', 'rejected'))
);

-- Enable RLS
ALTER TABLE public.parent_athlete_requests ENABLE ROW LEVEL SECURITY;

-- Parents can create and view their own requests
CREATE POLICY "Parents can manage own requests"
ON public.parent_athlete_requests
FOR ALL
USING (auth.uid() = parent_user_id)
WITH CHECK (auth.uid() = parent_user_id);

-- Athletes can view requests sent to them (by email match or user_id)
CREATE POLICY "Athletes can view requests for them"
ON public.parent_athlete_requests
FOR SELECT
USING (auth.uid() = athlete_user_id);

-- Athletes can update requests for them (to approve/reject)
CREATE POLICY "Athletes can respond to requests"
ON public.parent_athlete_requests
FOR UPDATE
USING (auth.uid() = athlete_user_id)
WITH CHECK (auth.uid() = athlete_user_id);