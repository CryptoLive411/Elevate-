-- Create app_role enum if not exists (add new roles)
DO $$ BEGIN
  -- Add new roles to existing enum if they don't exist
  ALTER TYPE public.app_role ADD VALUE IF NOT EXISTS 'parent';
  ALTER TYPE public.app_role ADD VALUE IF NOT EXISTS 'academy_admin';
EXCEPTION
  WHEN duplicate_object THEN null;
END $$;

-- Create parent_profiles table
CREATE TABLE public.parent_profiles (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  linked_athlete_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  phone TEXT,
  preferred_language TEXT DEFAULT 'en',
  notifications_enabled BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  UNIQUE(user_id)
);

-- Create coach_profiles table
CREATE TABLE public.coach_profiles (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  college_name TEXT,
  division TEXT,
  conference TEXT,
  location TEXT,
  recruiting_needs JSONB DEFAULT '[]'::jsonb,
  bio TEXT,
  website_url TEXT,
  is_verified BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  UNIQUE(user_id)
);

-- Create mentor_profiles table
CREATE TABLE public.mentor_profiles (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  specialty TEXT,
  experience_level TEXT,
  hourly_rate_cents INTEGER,
  bio TEXT,
  certifications TEXT[],
  is_verified BOOLEAN DEFAULT false,
  stripe_account_id TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  UNIQUE(user_id)
);

-- Create mentor_services table
CREATE TABLE public.mentor_services (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  mentor_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  category TEXT NOT NULL,
  duration_minutes INTEGER NOT NULL DEFAULT 60,
  price_cents INTEGER NOT NULL,
  is_online BOOLEAN DEFAULT true,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Create academies table
CREATE TABLE public.academies (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  admin_user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  location TEXT,
  city TEXT,
  state TEXT,
  country TEXT DEFAULT 'USA',
  website_url TEXT,
  logo_url TEXT,
  description TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Create academy_athletes junction table
CREATE TABLE public.academy_athletes (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID NOT NULL REFERENCES public.academies(id) ON DELETE CASCADE,
  athlete_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  status TEXT DEFAULT 'active',
  joined_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  UNIQUE(academy_id, athlete_id)
);

-- Create saved_athletes table for coaches
CREATE TABLE public.saved_athletes (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  coach_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  athlete_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  UNIQUE(coach_id, athlete_id)
);

-- Create subscriptions table
CREATE TABLE public.subscriptions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  plan_type TEXT NOT NULL DEFAULT 'free',
  status TEXT NOT NULL DEFAULT 'active',
  stripe_customer_id TEXT,
  stripe_subscription_id TEXT,
  current_period_start TIMESTAMP WITH TIME ZONE,
  current_period_end TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  UNIQUE(user_id)
);

-- Create ai_chat_history table
CREATE TABLE public.ai_chat_history (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL,
  content TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Add visibility column to profiles if not exists
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS visibility TEXT DEFAULT 'public';

-- Enable RLS on all new tables
ALTER TABLE public.parent_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coach_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentor_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentor_services ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academy_athletes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saved_athletes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_chat_history ENABLE ROW LEVEL SECURITY;

-- RLS Policies for parent_profiles
CREATE POLICY "Users can view all parent profiles" ON public.parent_profiles FOR SELECT USING (true);
CREATE POLICY "Users can insert own parent profile" ON public.parent_profiles FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own parent profile" ON public.parent_profiles FOR UPDATE USING (auth.uid() = user_id);

-- RLS Policies for coach_profiles
CREATE POLICY "Coach profiles viewable by everyone" ON public.coach_profiles FOR SELECT USING (true);
CREATE POLICY "Users can insert own coach profile" ON public.coach_profiles FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own coach profile" ON public.coach_profiles FOR UPDATE USING (auth.uid() = user_id);

-- RLS Policies for mentor_profiles
CREATE POLICY "Mentor profiles viewable by everyone" ON public.mentor_profiles FOR SELECT USING (true);
CREATE POLICY "Users can insert own mentor profile" ON public.mentor_profiles FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own mentor profile" ON public.mentor_profiles FOR UPDATE USING (auth.uid() = user_id);

-- RLS Policies for mentor_services
CREATE POLICY "Active services viewable by everyone" ON public.mentor_services FOR SELECT USING (is_active = true);
CREATE POLICY "Mentors can manage own services" ON public.mentor_services FOR ALL USING (auth.uid() = mentor_id) WITH CHECK (auth.uid() = mentor_id);

-- RLS Policies for academies
CREATE POLICY "Academies viewable by everyone" ON public.academies FOR SELECT USING (true);
CREATE POLICY "Admins can manage own academy" ON public.academies FOR ALL USING (auth.uid() = admin_user_id) WITH CHECK (auth.uid() = admin_user_id);

-- RLS Policies for academy_athletes
CREATE POLICY "Academy athletes viewable by academy admin and athlete" ON public.academy_athletes FOR SELECT USING (
  athlete_id = auth.uid() OR 
  EXISTS (SELECT 1 FROM public.academies WHERE id = academy_id AND admin_user_id = auth.uid())
);
CREATE POLICY "Academy admins can manage athletes" ON public.academy_athletes FOR ALL USING (
  EXISTS (SELECT 1 FROM public.academies WHERE id = academy_id AND admin_user_id = auth.uid())
) WITH CHECK (
  EXISTS (SELECT 1 FROM public.academies WHERE id = academy_id AND admin_user_id = auth.uid())
);

-- RLS Policies for saved_athletes
CREATE POLICY "Coaches can view own saved athletes" ON public.saved_athletes FOR SELECT USING (auth.uid() = coach_id);
CREATE POLICY "Coaches can manage saved athletes" ON public.saved_athletes FOR ALL USING (auth.uid() = coach_id) WITH CHECK (auth.uid() = coach_id);

-- RLS Policies for subscriptions
CREATE POLICY "Users can view own subscription" ON public.subscriptions FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own subscription" ON public.subscriptions FOR INSERT WITH CHECK (auth.uid() = user_id);

-- RLS Policies for ai_chat_history
CREATE POLICY "Users can view own chat history" ON public.ai_chat_history FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own chat messages" ON public.ai_chat_history FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can delete own chat history" ON public.ai_chat_history FOR DELETE USING (auth.uid() = user_id);