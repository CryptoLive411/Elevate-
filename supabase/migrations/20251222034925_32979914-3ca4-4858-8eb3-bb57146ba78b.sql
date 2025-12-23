-- Performance indexes for hot query paths

-- Posts/Feed indexes
CREATE INDEX IF NOT EXISTS idx_posts_created_at ON public.posts(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_posts_author_id ON public.posts(author_id);
CREATE INDEX IF NOT EXISTS idx_post_likes_post_user ON public.post_likes(post_id, user_id);

-- Messages/Threads indexes
CREATE INDEX IF NOT EXISTS idx_messages_thread_created ON public.messages(thread_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_threads_user_a ON public.threads(user_a_id);
CREATE INDEX IF NOT EXISTS idx_threads_user_b ON public.threads(user_b_id);
CREATE INDEX IF NOT EXISTS idx_threads_last_message ON public.threads(last_message_at DESC);

-- Showcases indexes
CREATE INDEX IF NOT EXISTS idx_showcases_start_date ON public.showcases(start_date);
CREATE INDEX IF NOT EXISTS idx_showcase_registrations_showcase_user ON public.showcase_registrations(showcase_id, user_id);

-- Academy indexes
CREATE INDEX IF NOT EXISTS idx_academy_athletes_academy ON public.academy_athletes(academy_id);
CREATE INDEX IF NOT EXISTS idx_academy_athletes_athlete ON public.academy_athletes(athlete_id);
CREATE INDEX IF NOT EXISTS idx_academy_events_academy_start ON public.academy_events(academy_id, start_time);

-- Mentor indexes
CREATE INDEX IF NOT EXISTS idx_offerings_mentor_active ON public.offerings(mentor_id, is_active);
CREATE INDEX IF NOT EXISTS idx_bookings_mentor_scheduled ON public.bookings(mentor_id, scheduled_at);
CREATE INDEX IF NOT EXISTS idx_bookings_buyer ON public.bookings(buyer_id);

-- Coach indexes
CREATE INDEX IF NOT EXISTS idx_coach_athlete_saves_coach ON public.coach_athlete_saves(coach_id, saved_at DESC);
CREATE INDEX IF NOT EXISTS idx_coach_recruiting_pipeline_coach ON public.coach_recruiting_pipeline(coach_id);

-- Profiles index for search
CREATE INDEX IF NOT EXISTS idx_profiles_sport ON public.profiles(sport);
CREATE INDEX IF NOT EXISTS idx_profiles_grad_year ON public.profiles(graduation_year);