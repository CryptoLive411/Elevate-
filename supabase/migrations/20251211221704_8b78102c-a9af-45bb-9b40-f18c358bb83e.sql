-- Parent appointments table
CREATE TABLE public.parent_appointments (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  parent_user_id UUID NOT NULL,
  athlete_user_id UUID,
  appointment_type TEXT NOT NULL CHECK (appointment_type IN ('call', 'video', 'review')),
  title TEXT NOT NULL,
  advisor_name TEXT NOT NULL,
  advisor_specialty TEXT,
  scheduled_at TIMESTAMPTZ NOT NULL,
  duration_minutes INTEGER NOT NULL DEFAULT 30,
  status TEXT NOT NULL DEFAULT 'upcoming' CHECK (status IN ('upcoming', 'completed', 'cancelled')),
  notes TEXT,
  meeting_link TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Athlete wellness entries table
CREATE TABLE public.athlete_wellness_entries (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id UUID NOT NULL,
  logged_by UUID NOT NULL,
  entry_date DATE NOT NULL DEFAULT CURRENT_DATE,
  training_hours NUMERIC(4,1),
  school_workload TEXT CHECK (school_workload IN ('light', 'moderate', 'heavy')),
  sleep_hours NUMERIC(3,1),
  nutrition_rating INTEGER CHECK (nutrition_rating BETWEEN 1 AND 5),
  injury_status TEXT CHECK (injury_status IN ('none', 'minor', 'recovering', 'serious')),
  injury_notes TEXT,
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Education resources table (for tracking progress/downloads)
CREATE TABLE public.education_resource_progress (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  resource_type TEXT NOT NULL,
  resource_id TEXT NOT NULL,
  completed_at TIMESTAMPTZ,
  downloaded_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(user_id, resource_type, resource_id)
);

-- Enable RLS
ALTER TABLE public.parent_appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.athlete_wellness_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.education_resource_progress ENABLE ROW LEVEL SECURITY;

-- Parent appointments policies
CREATE POLICY "Parents can view their appointments" ON public.parent_appointments 
  FOR SELECT USING (auth.uid() = parent_user_id);

CREATE POLICY "Parents can create appointments" ON public.parent_appointments 
  FOR INSERT WITH CHECK (auth.uid() = parent_user_id);

CREATE POLICY "Parents can update their appointments" ON public.parent_appointments 
  FOR UPDATE USING (auth.uid() = parent_user_id);

CREATE POLICY "Parents can delete their appointments" ON public.parent_appointments 
  FOR DELETE USING (auth.uid() = parent_user_id);

-- Wellness entries policies (parents and athletes can access)
CREATE POLICY "Users can view wellness for their linked athletes" ON public.athlete_wellness_entries 
  FOR SELECT USING (
    auth.uid() = athlete_id 
    OR auth.uid() = logged_by 
    OR auth.uid() IN (SELECT user_id FROM parent_profiles WHERE linked_athlete_id = athlete_id)
  );

CREATE POLICY "Users can create wellness entries" ON public.athlete_wellness_entries 
  FOR INSERT WITH CHECK (auth.uid() = logged_by);

CREATE POLICY "Users can update their wellness entries" ON public.athlete_wellness_entries 
  FOR UPDATE USING (auth.uid() = logged_by);

-- Education progress policies
CREATE POLICY "Users can view their education progress" ON public.education_resource_progress 
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can track education progress" ON public.education_resource_progress 
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update education progress" ON public.education_resource_progress 
  FOR UPDATE USING (auth.uid() = user_id);