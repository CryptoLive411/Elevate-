-- Create table to track when coaches view athlete profiles
CREATE TABLE public.coach_profile_views (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  coach_id UUID NOT NULL,
  athlete_id UUID NOT NULL,
  viewed_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(coach_id, athlete_id, viewed_at)
);

-- Create index for fast lookups by athlete
CREATE INDEX idx_coach_profile_views_athlete ON public.coach_profile_views(athlete_id, viewed_at DESC);
CREATE INDEX idx_coach_profile_views_coach ON public.coach_profile_views(coach_id);

-- Enable RLS
ALTER TABLE public.coach_profile_views ENABLE ROW LEVEL SECURITY;

-- Athletes can view who looked at their profile
CREATE POLICY "Athletes can view their own profile views"
ON public.coach_profile_views
FOR SELECT
USING (auth.uid() = athlete_id);

-- Coaches can insert views (when they view a profile)
CREATE POLICY "Coaches can record profile views"
ON public.coach_profile_views
FOR INSERT
WITH CHECK (auth.uid() = coach_id);

-- Enable realtime for instant notifications
ALTER PUBLICATION supabase_realtime ADD TABLE public.coach_profile_views;