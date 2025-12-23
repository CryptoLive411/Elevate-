-- Add new columns to showcases table for enhanced functionality
ALTER TABLE public.showcases 
ADD COLUMN IF NOT EXISTS event_type text DEFAULT 'showcase',
ADD COLUMN IF NOT EXISTS min_gpa numeric,
ADD COLUMN IF NOT EXISTS min_club_level text,
ADD COLUMN IF NOT EXISTS age_min integer,
ADD COLUMN IF NOT EXISTS age_max integer,
ADD COLUMN IF NOT EXISTS experience_required boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS position_preferences text[],
ADD COLUMN IF NOT EXISTS host_university_id uuid REFERENCES public.universities(id),
ADD COLUMN IF NOT EXISTS source_type text DEFAULT 'internal',
ADD COLUMN IF NOT EXISTS source_url text,
ADD COLUMN IF NOT EXISTS is_featured boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS is_invitation_only boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS rating_avg numeric DEFAULT 0,
ADD COLUMN IF NOT EXISTS rating_count integer DEFAULT 0,
ADD COLUMN IF NOT EXISTS latitude numeric,
ADD COLUMN IF NOT EXISTS longitude numeric,
ADD COLUMN IF NOT EXISTS country text DEFAULT 'USA',
ADD COLUMN IF NOT EXISTS coaches_attending jsonb DEFAULT '[]'::jsonb,
ADD COLUMN IF NOT EXISTS highlights text[],
ADD COLUMN IF NOT EXISTS what_to_bring text[],
ADD COLUMN IF NOT EXISTS refund_policy text,
ADD COLUMN IF NOT EXISTS early_bird_deadline timestamp with time zone,
ADD COLUMN IF NOT EXISTS early_bird_price_cents integer,
ADD COLUMN IF NOT EXISTS schedule jsonb DEFAULT '[]'::jsonb,
ADD COLUMN IF NOT EXISTS faq jsonb DEFAULT '[]'::jsonb;

-- Create showcase reviews table
CREATE TABLE IF NOT EXISTS public.showcase_reviews (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  showcase_id uuid NOT NULL REFERENCES public.showcases(id) ON DELETE CASCADE,
  user_id uuid NOT NULL,
  rating integer NOT NULL CHECK (rating >= 1 AND rating <= 5),
  review_text text,
  is_verified_attendee boolean DEFAULT false,
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now(),
  UNIQUE(showcase_id, user_id)
);

-- Create showcase saved/wishlist table
CREATE TABLE IF NOT EXISTS public.showcase_saved (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  showcase_id uuid NOT NULL REFERENCES public.showcases(id) ON DELETE CASCADE,
  user_id uuid NOT NULL,
  notify_on_open boolean DEFAULT true,
  notify_on_low_spots boolean DEFAULT true,
  created_at timestamp with time zone DEFAULT now(),
  UNIQUE(showcase_id, user_id)
);

-- Enable RLS
ALTER TABLE public.showcase_reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.showcase_saved ENABLE ROW LEVEL SECURITY;

-- RLS policies for reviews
CREATE POLICY "Reviews viewable by everyone" ON public.showcase_reviews FOR SELECT USING (true);
CREATE POLICY "Users can insert own reviews" ON public.showcase_reviews FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own reviews" ON public.showcase_reviews FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can delete own reviews" ON public.showcase_reviews FOR DELETE USING (auth.uid() = user_id);

-- RLS policies for saved showcases
CREATE POLICY "Users can manage own saved showcases" ON public.showcase_saved FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Update showcase_registrations to add more fields
ALTER TABLE public.showcase_registrations
ADD COLUMN IF NOT EXISTS payment_status text DEFAULT 'pending',
ADD COLUMN IF NOT EXISTS stripe_payment_intent text,
ADD COLUMN IF NOT EXISTS waiver_signed boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS photo_release_signed boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS medical_info_provided boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS qr_code text,
ADD COLUMN IF NOT EXISTS checked_in boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS checked_in_at timestamp with time zone;