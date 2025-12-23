-- Add additional fields to coach_profiles
ALTER TABLE public.coach_profiles 
ADD COLUMN IF NOT EXISTS coach_role text DEFAULT 'assistant',
ADD COLUMN IF NOT EXISTS sport text DEFAULT 'Soccer',
ADD COLUMN IF NOT EXISTS cover_photo_url text,
ADD COLUMN IF NOT EXISTS school_email text,
ADD COLUMN IF NOT EXISTS school_email_verified boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS office_phone text,
ADD COLUMN IF NOT EXISTS office_location text,
ADD COLUMN IF NOT EXISTS calendar_link text,
ADD COLUMN IF NOT EXISTS assistant_contact text,
ADD COLUMN IF NOT EXISTS twitter_url text,
ADD COLUMN IF NOT EXISTS instagram_url text,
ADD COLUMN IF NOT EXISTS program_website_url text,
ADD COLUMN IF NOT EXISTS program_youtube_url text,
ADD COLUMN IF NOT EXISTS coaching_philosophy text,
ADD COLUMN IF NOT EXISTS playing_style_notes text,
ADD COLUMN IF NOT EXISTS years_at_school integer,
ADD COLUMN IF NOT EXISTS previous_experience jsonb DEFAULT '[]'::jsonb,
ADD COLUMN IF NOT EXISTS achievements text[] DEFAULT '{}',
ADD COLUMN IF NOT EXISTS championships text[] DEFAULT '{}',
ADD COLUMN IF NOT EXISTS committed_players jsonb DEFAULT '[]'::jsonb,
ADD COLUMN IF NOT EXISTS current_recruiting_needs jsonb DEFAULT '{}'::jsonb,
ADD COLUMN IF NOT EXISTS contact_visibility text DEFAULT 'public',
ADD COLUMN IF NOT EXISTS international_recruiting boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS transfer_recruiting boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS university_id uuid REFERENCES public.universities(id);

-- Create coach availability table
CREATE TABLE IF NOT EXISTS public.coach_availability (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  coach_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  availability_type text NOT NULL DEFAULT 'call', -- 'call', 'campus_visit', 'showcase', 'camp'
  title text,
  description text,
  start_time timestamp with time zone NOT NULL,
  end_time timestamp with time zone NOT NULL,
  location text,
  is_public boolean DEFAULT true,
  max_slots integer DEFAULT 1,
  booked_slots integer DEFAULT 0,
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.coach_availability ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Coaches can manage own availability"
ON public.coach_availability
FOR ALL
USING (auth.uid() = coach_id)
WITH CHECK (auth.uid() = coach_id);

CREATE POLICY "Everyone can view public availability"
ON public.coach_availability
FOR SELECT
USING (is_public = true);

-- Create coach activity log table
CREATE TABLE IF NOT EXISTS public.coach_activity_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  coach_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  activity_type text NOT NULL, -- 'showcase_attended', 'camp_hosted', 'evaluation_submitted', 'webinar_hosted', 'scouting_event'
  title text NOT NULL,
  description text,
  event_date timestamp with time zone,
  location text,
  related_id uuid, -- can reference showcases, camps, etc.
  metadata jsonb DEFAULT '{}',
  created_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.coach_activity_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Coaches can manage own activity"
ON public.coach_activity_log
FOR ALL
USING (auth.uid() = coach_id)
WITH CHECK (auth.uid() = coach_id);

CREATE POLICY "Everyone can view coach activity"
ON public.coach_activity_log
FOR SELECT
USING (true);

-- Create coach reviews table
CREATE TABLE IF NOT EXISTS public.coach_reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  coach_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  reviewer_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  rating integer NOT NULL CHECK (rating >= 1 AND rating <= 5),
  professionalism_rating integer CHECK (professionalism_rating >= 1 AND professionalism_rating <= 5),
  communication_rating integer CHECK (communication_rating >= 1 AND communication_rating <= 5),
  development_rating integer CHECK (development_rating >= 1 AND development_rating <= 5),
  review_text text,
  is_verified_player boolean DEFAULT false,
  is_approved boolean DEFAULT false, -- moderation
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now(),
  UNIQUE(coach_id, reviewer_id)
);

ALTER TABLE public.coach_reviews ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can create reviews"
ON public.coach_reviews
FOR INSERT
WITH CHECK (auth.uid() = reviewer_id);

CREATE POLICY "Users can update own reviews"
ON public.coach_reviews
FOR UPDATE
USING (auth.uid() = reviewer_id);

CREATE POLICY "Approved reviews are public"
ON public.coach_reviews
FOR SELECT
USING (is_approved = true OR auth.uid() = coach_id OR auth.uid() = reviewer_id);

-- Create coach availability requests table
CREATE TABLE IF NOT EXISTS public.coach_availability_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  availability_id uuid NOT NULL REFERENCES public.coach_availability(id) ON DELETE CASCADE,
  athlete_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  coach_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  status text DEFAULT 'pending', -- 'pending', 'confirmed', 'declined', 'cancelled'
  notes text,
  created_at timestamp with time zone DEFAULT now(),
  responded_at timestamp with time zone
);

ALTER TABLE public.coach_availability_requests ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Athletes can request availability"
ON public.coach_availability_requests
FOR INSERT
WITH CHECK (auth.uid() = athlete_id);

CREATE POLICY "Users can view their requests"
ON public.coach_availability_requests
FOR SELECT
USING (auth.uid() = athlete_id OR auth.uid() = coach_id);

CREATE POLICY "Coaches can respond to requests"
ON public.coach_availability_requests
FOR UPDATE
USING (auth.uid() = coach_id);

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_coach_availability_coach_id ON public.coach_availability(coach_id);
CREATE INDEX IF NOT EXISTS idx_coach_activity_log_coach_id ON public.coach_activity_log(coach_id);
CREATE INDEX IF NOT EXISTS idx_coach_reviews_coach_id ON public.coach_reviews(coach_id);