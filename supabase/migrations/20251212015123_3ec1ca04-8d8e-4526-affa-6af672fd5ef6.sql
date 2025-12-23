-- =====================================================
-- MENTOR MARKETPLACE ENHANCEMENT MIGRATION
-- =====================================================

-- 1. Add new fields to mentor_profiles for enhanced profile
ALTER TABLE public.mentor_profiles 
ADD COLUMN IF NOT EXISTS video_intro_url text,
ADD COLUMN IF NOT EXISTS resume_clubs_coached text[],
ADD COLUMN IF NOT EXISTS resume_college_programs text[],
ADD COLUMN IF NOT EXISTS resume_pro_experience text,
ADD COLUMN IF NOT EXISTS playing_background text,
ADD COLUMN IF NOT EXISTS accolades text[],
ADD COLUMN IF NOT EXISTS is_background_checked boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS id_verified boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS verification_documents text[],
ADD COLUMN IF NOT EXISTS response_time_hours integer,
ADD COLUMN IF NOT EXISTS featured_until timestamp with time zone;

-- 2. Create mentor_success_stories table for client testimonials
CREATE TABLE IF NOT EXISTS public.mentor_success_stories (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  mentor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  athlete_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  title text NOT NULL,
  before_description text,
  after_description text,
  improvement_metrics jsonb DEFAULT '{}',
  commitment_info text,
  testimonial_text text,
  testimonial_video_url text,
  is_featured boolean DEFAULT false,
  is_approved boolean DEFAULT true,
  created_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.mentor_success_stories ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Success stories viewable by everyone"
  ON public.mentor_success_stories FOR SELECT
  USING (is_approved = true);

CREATE POLICY "Mentors can manage own success stories"
  ON public.mentor_success_stories FOR ALL
  USING (auth.uid() = mentor_id)
  WITH CHECK (auth.uid() = mentor_id);

-- 3. Create mentor_packages table for session bundles and subscriptions
CREATE TABLE IF NOT EXISTS public.mentor_packages (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  mentor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text,
  package_type text NOT NULL DEFAULT 'bundle', -- 'bundle', 'subscription'
  num_sessions integer, -- for bundles
  recurring_interval text, -- 'week', 'month' for subscriptions
  price_cents integer NOT NULL,
  original_price_cents integer,
  discount_percent integer,
  includes text[],
  is_featured boolean DEFAULT false,
  is_active boolean DEFAULT true,
  max_athletes integer,
  stripe_price_id text,
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.mentor_packages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Packages viewable by everyone"
  ON public.mentor_packages FOR SELECT
  USING (is_active = true);

CREATE POLICY "Mentors can manage own packages"
  ON public.mentor_packages FOR ALL
  USING (auth.uid() = mentor_id)
  WITH CHECK (auth.uid() = mentor_id);

-- 4. Create mentor_athlete_progress table for tracking athlete development
CREATE TABLE IF NOT EXISTS public.mentor_athlete_progress (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  mentor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  athlete_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  metric_type text NOT NULL, -- 'speed', 'technical', 'mental', 'academic', 'fitness'
  metric_name text NOT NULL,
  initial_value text,
  current_value text,
  goal_value text,
  unit text,
  notes text,
  measured_at timestamp with time zone DEFAULT now(),
  created_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.mentor_athlete_progress ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Mentors can manage athlete progress"
  ON public.mentor_athlete_progress FOR ALL
  USING (auth.uid() = mentor_id)
  WITH CHECK (auth.uid() = mentor_id);

CREATE POLICY "Athletes can view own progress"
  ON public.mentor_athlete_progress FOR SELECT
  USING (auth.uid() = athlete_id);

-- 5. Create mentor_session_notes table for session summaries
CREATE TABLE IF NOT EXISTS public.mentor_session_notes (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  booking_id uuid NOT NULL REFERENCES public.bookings(id) ON DELETE CASCADE,
  mentor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  athlete_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  session_summary text,
  homework_assignments text[],
  training_focus text[],
  next_steps text,
  private_notes text, -- only mentor can see
  attachments text[],
  video_timestamps jsonb, -- key moments in videos
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.mentor_session_notes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Mentors can manage session notes"
  ON public.mentor_session_notes FOR ALL
  USING (auth.uid() = mentor_id)
  WITH CHECK (auth.uid() = mentor_id);

CREATE POLICY "Athletes can view non-private notes"
  ON public.mentor_session_notes FOR SELECT
  USING (auth.uid() = athlete_id);

-- 6. Create mentor_athlete_tasks table for homework assignments
CREATE TABLE IF NOT EXISTS public.mentor_athlete_tasks (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  mentor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  athlete_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  booking_id uuid REFERENCES public.bookings(id) ON DELETE SET NULL,
  title text NOT NULL,
  description text,
  task_type text DEFAULT 'general', -- 'drill', 'video_review', 'research', 'fitness', 'general'
  due_date timestamp with time zone,
  attachments text[],
  video_url text,
  completion_notes text,
  completed_at timestamp with time zone,
  status text DEFAULT 'pending', -- 'pending', 'in_progress', 'completed', 'overdue'
  priority text DEFAULT 'medium', -- 'low', 'medium', 'high'
  created_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.mentor_athlete_tasks ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Mentors can manage tasks"
  ON public.mentor_athlete_tasks FOR ALL
  USING (auth.uid() = mentor_id)
  WITH CHECK (auth.uid() = mentor_id);

CREATE POLICY "Athletes can view and update own tasks"
  ON public.mentor_athlete_tasks FOR ALL
  USING (auth.uid() = athlete_id)
  WITH CHECK (auth.uid() = athlete_id);

-- 7. Create mentor_content table for the content hub
CREATE TABLE IF NOT EXISTS public.mentor_content (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  mentor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  content_type text NOT NULL, -- 'video', 'article', 'guide', 'workout', 'drill'
  description text,
  content_text text, -- for articles
  video_url text,
  thumbnail_url text,
  attachments text[],
  category text,
  tags text[],
  is_premium boolean DEFAULT false,
  view_count integer DEFAULT 0,
  like_count integer DEFAULT 0,
  is_published boolean DEFAULT true,
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.mentor_content ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Published content viewable by everyone"
  ON public.mentor_content FOR SELECT
  USING (is_published = true);

CREATE POLICY "Mentors can manage own content"
  ON public.mentor_content FOR ALL
  USING (auth.uid() = mentor_id)
  WITH CHECK (auth.uid() = mentor_id);

-- 8. Create mentor_content_follows for athletes following mentors
CREATE TABLE IF NOT EXISTS public.mentor_content_follows (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  mentor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamp with time zone DEFAULT now(),
  UNIQUE (athlete_id, mentor_id)
);

ALTER TABLE public.mentor_content_follows ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own follows"
  ON public.mentor_content_follows FOR ALL
  USING (auth.uid() = athlete_id)
  WITH CHECK (auth.uid() = athlete_id);

CREATE POLICY "Mentors can see their followers"
  ON public.mentor_content_follows FOR SELECT
  USING (auth.uid() = mentor_id);

-- 9. Add additional fields to mentor_services for more offerings
ALTER TABLE public.mentor_services
ADD COLUMN IF NOT EXISTS is_group_session boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS includes text[],
ADD COLUMN IF NOT EXISTS prerequisites text,
ADD COLUMN IF NOT EXISTS skill_level text; -- 'beginner', 'intermediate', 'advanced', 'all'

-- 10. Add additional fields to bookings for better tracking
ALTER TABLE public.bookings
ADD COLUMN IF NOT EXISTS package_id uuid REFERENCES public.mentor_packages(id) ON DELETE SET NULL,
ADD COLUMN IF NOT EXISTS session_number integer, -- which session in a package
ADD COLUMN IF NOT EXISTS athlete_rating integer,
ADD COLUMN IF NOT EXISTS athlete_feedback text,
ADD COLUMN IF NOT EXISTS mentor_rating integer,
ADD COLUMN IF NOT EXISTS mentor_feedback text,
ADD COLUMN IF NOT EXISTS rescheduled_from uuid,
ADD COLUMN IF NOT EXISTS cancelled_reason text;

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_mentor_success_stories_mentor ON public.mentor_success_stories(mentor_id);
CREATE INDEX IF NOT EXISTS idx_mentor_packages_mentor ON public.mentor_packages(mentor_id);
CREATE INDEX IF NOT EXISTS idx_mentor_athlete_progress_mentor ON public.mentor_athlete_progress(mentor_id);
CREATE INDEX IF NOT EXISTS idx_mentor_athlete_progress_athlete ON public.mentor_athlete_progress(athlete_id);
CREATE INDEX IF NOT EXISTS idx_mentor_session_notes_booking ON public.mentor_session_notes(booking_id);
CREATE INDEX IF NOT EXISTS idx_mentor_athlete_tasks_athlete ON public.mentor_athlete_tasks(athlete_id);
CREATE INDEX IF NOT EXISTS idx_mentor_content_mentor ON public.mentor_content(mentor_id);
CREATE INDEX IF NOT EXISTS idx_mentor_content_type ON public.mentor_content(content_type);
CREATE INDEX IF NOT EXISTS idx_mentor_content_follows_mentor ON public.mentor_content_follows(mentor_id);