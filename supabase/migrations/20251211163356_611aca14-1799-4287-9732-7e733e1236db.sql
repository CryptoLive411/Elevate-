-- Enhance mentor_profiles table with more fields for full marketplace
ALTER TABLE public.mentor_profiles 
ADD COLUMN IF NOT EXISTS headline text,
ADD COLUMN IF NOT EXISTS city text,
ADD COLUMN IF NOT EXISTS country text DEFAULT 'USA',
ADD COLUMN IF NOT EXISTS years_experience integer,
ADD COLUMN IF NOT EXISTS languages text[] DEFAULT '{English}',
ADD COLUMN IF NOT EXISTS rating_average numeric DEFAULT 0,
ADD COLUMN IF NOT EXISTS rating_count integer DEFAULT 0,
ADD COLUMN IF NOT EXISTS total_sessions_completed integer DEFAULT 0,
ADD COLUMN IF NOT EXISTS online_only boolean DEFAULT false;

-- Enhance mentor_services table with format and max_athletes
ALTER TABLE public.mentor_services
ADD COLUMN IF NOT EXISTS format text DEFAULT 'Online',
ADD COLUMN IF NOT EXISTS max_athletes integer DEFAULT 1,
ADD COLUMN IF NOT EXISTS location_text text;

-- Create mentor_availability table
CREATE TABLE IF NOT EXISTS public.mentor_availability (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  mentor_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  weekday integer NOT NULL CHECK (weekday >= 0 AND weekday <= 6),
  start_time time NOT NULL,
  end_time time NOT NULL,
  time_zone text DEFAULT 'America/New_York',
  created_at timestamp with time zone DEFAULT now(),
  UNIQUE(mentor_id, weekday, start_time)
);

-- Enable RLS on mentor_availability
ALTER TABLE public.mentor_availability ENABLE ROW LEVEL SECURITY;

-- RLS policies for mentor_availability
CREATE POLICY "Anyone can view mentor availability"
ON public.mentor_availability FOR SELECT
USING (true);

CREATE POLICY "Mentors can manage own availability"
ON public.mentor_availability FOR ALL
USING (auth.uid() = mentor_id)
WITH CHECK (auth.uid() = mentor_id);

-- Create mentor_reviews table
CREATE TABLE IF NOT EXISTS public.mentor_reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id uuid REFERENCES public.bookings(id) ON DELETE CASCADE,
  athlete_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  mentor_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  rating integer NOT NULL CHECK (rating >= 1 AND rating <= 5),
  title text,
  review_text text,
  created_at timestamp with time zone DEFAULT now(),
  UNIQUE(booking_id)
);

-- Enable RLS on mentor_reviews
ALTER TABLE public.mentor_reviews ENABLE ROW LEVEL SECURITY;

-- RLS policies for mentor_reviews
CREATE POLICY "Anyone can view mentor reviews"
ON public.mentor_reviews FOR SELECT
USING (true);

CREATE POLICY "Athletes can create reviews for their bookings"
ON public.mentor_reviews FOR INSERT
WITH CHECK (auth.uid() = athlete_id);

CREATE POLICY "Athletes can update own reviews"
ON public.mentor_reviews FOR UPDATE
USING (auth.uid() = athlete_id);

CREATE POLICY "Athletes can delete own reviews"
ON public.mentor_reviews FOR DELETE
USING (auth.uid() = athlete_id);

-- Add scheduled_at and meeting_link to bookings if not exists
ALTER TABLE public.bookings
ADD COLUMN IF NOT EXISTS meeting_link text,
ADD COLUMN IF NOT EXISTS location_text text,
ADD COLUMN IF NOT EXISTS notes_for_mentor text,
ADD COLUMN IF NOT EXISTS notes_for_athlete text,
ADD COLUMN IF NOT EXISTS price_at_booking integer;

-- Create function to update mentor rating averages
CREATE OR REPLACE FUNCTION public.update_mentor_rating()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.mentor_profiles
  SET 
    rating_average = (
      SELECT COALESCE(AVG(rating), 0)
      FROM public.mentor_reviews
      WHERE mentor_id = NEW.mentor_id
    ),
    rating_count = (
      SELECT COUNT(*)
      FROM public.mentor_reviews
      WHERE mentor_id = NEW.mentor_id
    )
  WHERE user_id = NEW.mentor_id;
  
  RETURN NEW;
END;
$$;

-- Create trigger for updating mentor ratings
DROP TRIGGER IF EXISTS update_mentor_rating_trigger ON public.mentor_reviews;
CREATE TRIGGER update_mentor_rating_trigger
AFTER INSERT OR UPDATE OR DELETE ON public.mentor_reviews
FOR EACH ROW
EXECUTE FUNCTION public.update_mentor_rating();