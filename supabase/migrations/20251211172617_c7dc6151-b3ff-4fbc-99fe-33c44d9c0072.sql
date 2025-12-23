-- Create table to track coach profile views
CREATE TABLE public.profile_views (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id uuid NOT NULL,
  viewer_id uuid NOT NULL,
  viewer_role text NOT NULL DEFAULT 'coach',
  viewed_at timestamp with time zone NOT NULL DEFAULT now(),
  source text DEFAULT 'browse'
);

-- Create table to track coach saves of athletes
CREATE TABLE public.coach_athlete_saves (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id uuid NOT NULL,
  coach_id uuid NOT NULL,
  saved_at timestamp with time zone NOT NULL DEFAULT now(),
  notes text,
  UNIQUE(athlete_id, coach_id)
);

-- Create table to track message interactions
CREATE TABLE public.message_interactions (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  message_id uuid NOT NULL,
  thread_id uuid NOT NULL,
  recipient_id uuid NOT NULL,
  sender_id uuid NOT NULL,
  interaction_type text NOT NULL, -- 'opened', 'replied', 'downloaded_resume', 'downloaded_video'
  interacted_at timestamp with time zone NOT NULL DEFAULT now()
);

-- Create table for enhanced college fit scores
CREATE TABLE public.college_fit_scores (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id uuid NOT NULL,
  university_id uuid NOT NULL REFERENCES public.universities(id) ON DELETE CASCADE,
  overall_score integer NOT NULL DEFAULT 0,
  gpa_score integer DEFAULT 0,
  budget_score integer DEFAULT 0,
  athletic_score integer DEFAULT 0,
  location_score integer DEFAULT 0,
  position_demand_score integer DEFAULT 0,
  showcase_score integer DEFAULT 0,
  video_score integer DEFAULT 0,
  grad_year_score integer DEFAULT 0,
  fit_reasons text[],
  calculated_at timestamp with time zone NOT NULL DEFAULT now(),
  UNIQUE(athlete_id, university_id)
);

-- Enable RLS
ALTER TABLE public.profile_views ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coach_athlete_saves ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.message_interactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.college_fit_scores ENABLE ROW LEVEL SECURITY;

-- RLS for profile_views: Athletes see their own views, coaches can insert
CREATE POLICY "Athletes can view their own profile views"
ON public.profile_views FOR SELECT
USING (auth.uid() = athlete_id);

CREATE POLICY "Anyone can insert profile views"
ON public.profile_views FOR INSERT
WITH CHECK (auth.uid() = viewer_id);

-- RLS for coach_athlete_saves: Athletes see when saved, coaches manage their saves
CREATE POLICY "Athletes can see who saved them"
ON public.coach_athlete_saves FOR SELECT
USING (auth.uid() = athlete_id OR auth.uid() = coach_id);

CREATE POLICY "Coaches can manage their saves"
ON public.coach_athlete_saves FOR ALL
USING (auth.uid() = coach_id)
WITH CHECK (auth.uid() = coach_id);

-- RLS for message_interactions: Recipients see their interactions
CREATE POLICY "Users can view their message interactions"
ON public.message_interactions FOR SELECT
USING (auth.uid() = recipient_id OR auth.uid() = sender_id);

CREATE POLICY "Users can insert message interactions"
ON public.message_interactions FOR INSERT
WITH CHECK (auth.uid() = recipient_id);

-- RLS for college_fit_scores: Athletes see their own scores
CREATE POLICY "Athletes can view their fit scores"
ON public.college_fit_scores FOR SELECT
USING (auth.uid() = athlete_id);

CREATE POLICY "System can manage fit scores"
ON public.college_fit_scores FOR ALL
USING (true)
WITH CHECK (true);

-- Enable realtime for profile_views and coach_athlete_saves
ALTER PUBLICATION supabase_realtime ADD TABLE public.profile_views;
ALTER PUBLICATION supabase_realtime ADD TABLE public.coach_athlete_saves;