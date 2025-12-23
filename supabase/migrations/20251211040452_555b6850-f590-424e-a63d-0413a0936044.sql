-- Add additional fields to universities table for better matching
ALTER TABLE public.universities ADD COLUMN IF NOT EXISTS enrollment_size integer;
ALTER TABLE public.universities ADD COLUMN IF NOT EXISTS school_type text DEFAULT 'public';
ALTER TABLE public.universities ADD COLUMN IF NOT EXISTS acceptance_rate numeric;
ALTER TABLE public.universities ADD COLUMN IF NOT EXISTS international_percentage numeric;
ALTER TABLE public.universities ADD COLUMN IF NOT EXISTS banner_url text;
ALTER TABLE public.universities ADD COLUMN IF NOT EXISTS facilities_images text[];
ALTER TABLE public.universities ADD COLUMN IF NOT EXISTS popular_majors text[];
ALTER TABLE public.universities ADD COLUMN IF NOT EXISTS scholarship_available boolean DEFAULT true;
ALTER TABLE public.universities ADD COLUMN IF NOT EXISTS state text;
ALTER TABLE public.universities ADD COLUMN IF NOT EXISTS region text;

-- Create athlete_saved_schools table with folders
CREATE TABLE IF NOT EXISTS public.athlete_saved_schools (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  university_id uuid NOT NULL REFERENCES public.universities(id) ON DELETE CASCADE,
  folder text DEFAULT 'unsorted',
  notes text,
  is_interested boolean DEFAULT false,
  contacted_coaches boolean DEFAULT false,
  created_at timestamp with time zone DEFAULT now(),
  UNIQUE(user_id, university_id)
);

ALTER TABLE public.athlete_saved_schools ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own saved schools"
ON public.athlete_saved_schools
FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- Create recently viewed schools table
CREATE TABLE IF NOT EXISTS public.recently_viewed_schools (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  university_id uuid NOT NULL REFERENCES public.universities(id) ON DELETE CASCADE,
  viewed_at timestamp with time zone DEFAULT now(),
  UNIQUE(user_id, university_id)
);

ALTER TABLE public.recently_viewed_schools ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own viewed schools"
ON public.recently_viewed_schools
FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- Create university coaches table
CREATE TABLE IF NOT EXISTS public.university_coaches (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  university_id uuid NOT NULL REFERENCES public.universities(id) ON DELETE CASCADE,
  name text NOT NULL,
  role text NOT NULL,
  email text,
  phone text,
  sport text DEFAULT 'Soccer',
  created_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.university_coaches ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Coaches viewable by everyone"
ON public.university_coaches
FOR SELECT
USING (true);

-- Create AI recommendations table
CREATE TABLE IF NOT EXISTS public.ai_university_recommendations (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  university_id uuid NOT NULL REFERENCES public.universities(id) ON DELETE CASCADE,
  match_score integer NOT NULL,
  academic_score integer,
  athletic_score integer,
  budget_score integer,
  location_score integer,
  reasons text[],
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now(),
  UNIQUE(user_id, university_id)
);

ALTER TABLE public.ai_university_recommendations ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own AI recommendations"
ON public.ai_university_recommendations
FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "System can manage AI recommendations"
ON public.ai_university_recommendations
FOR ALL
USING (true)
WITH CHECK (true);