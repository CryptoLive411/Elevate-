-- Create parent_athlete_link_requests table for in-app linking
CREATE TABLE IF NOT EXISTS public.parent_athlete_link_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  athlete_email TEXT NOT NULL,
  athlete_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  relationship TEXT DEFAULT 'parent',
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'rejected')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  responded_at TIMESTAMP WITH TIME ZONE,
  UNIQUE(parent_id, athlete_email)
);

-- Enable RLS
ALTER TABLE public.parent_athlete_link_requests ENABLE ROW LEVEL SECURITY;

-- Parents can view their own link requests
CREATE POLICY "Parents can view their own link requests"
ON public.parent_athlete_link_requests
FOR SELECT
USING (auth.uid() = parent_id);

-- Athletes can view link requests sent to them (by email match)
CREATE POLICY "Athletes can view requests sent to them"
ON public.parent_athlete_link_requests
FOR SELECT
USING (
  athlete_id = auth.uid() OR 
  athlete_email = (SELECT email FROM auth.users WHERE id = auth.uid())
);

-- Parents can create link requests
CREATE POLICY "Parents can create link requests"
ON public.parent_athlete_link_requests
FOR INSERT
WITH CHECK (auth.uid() = parent_id);

-- Athletes can update requests sent to them (accept/reject)
CREATE POLICY "Athletes can update requests sent to them"
ON public.parent_athlete_link_requests
FOR UPDATE
USING (
  athlete_id = auth.uid() OR 
  athlete_email = (SELECT email FROM auth.users WHERE id = auth.uid())
);

-- Parents can delete their own pending requests
CREATE POLICY "Parents can delete their pending requests"
ON public.parent_athlete_link_requests
FOR DELETE
USING (auth.uid() = parent_id AND status = 'pending');

-- Create function to auto-set athlete_id when email matches
CREATE OR REPLACE FUNCTION public.set_athlete_id_from_email()
RETURNS TRIGGER AS $$
BEGIN
  -- Try to find a user with the given email
  SELECT id INTO NEW.athlete_id 
  FROM auth.users 
  WHERE email = NEW.athlete_email;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Create trigger to auto-populate athlete_id
CREATE TRIGGER set_athlete_id_on_link_request
  BEFORE INSERT ON public.parent_athlete_link_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.set_athlete_id_from_email();