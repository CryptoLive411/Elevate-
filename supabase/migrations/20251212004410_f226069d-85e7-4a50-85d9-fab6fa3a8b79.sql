-- Create parent_athlete_links table for multiple children support
CREATE TABLE public.parent_athlete_links (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  parent_user_id UUID NOT NULL,
  athlete_user_id UUID NOT NULL,
  linked_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  status TEXT NOT NULL DEFAULT 'active',
  UNIQUE(parent_user_id, athlete_user_id)
);

-- Enable RLS
ALTER TABLE public.parent_athlete_links ENABLE ROW LEVEL SECURITY;

-- Parents can manage their own links
CREATE POLICY "Parents can manage own links"
  ON public.parent_athlete_links
  FOR ALL
  USING (auth.uid() = parent_user_id)
  WITH CHECK (auth.uid() = parent_user_id);

-- Athletes can view links to them
CREATE POLICY "Athletes can view their links"
  ON public.parent_athlete_links
  FOR SELECT
  USING (auth.uid() = athlete_user_id);

-- Migrate existing linked_athlete_id from parent_profiles to new table
INSERT INTO public.parent_athlete_links (parent_user_id, athlete_user_id, status)
SELECT user_id, linked_athlete_id, 'active'
FROM public.parent_profiles
WHERE linked_athlete_id IS NOT NULL;