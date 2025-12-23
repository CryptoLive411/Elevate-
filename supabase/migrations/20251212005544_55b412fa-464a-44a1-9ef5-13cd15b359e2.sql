-- Coach recruiting pipeline stages
CREATE TABLE public.coach_recruiting_pipeline (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  coach_id UUID NOT NULL,
  athlete_id UUID NOT NULL,
  stage TEXT NOT NULL DEFAULT 'evaluating',
  priority TEXT DEFAULT 'medium',
  tags TEXT[] DEFAULT '{}',
  notes TEXT,
  last_contacted_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  UNIQUE(coach_id, athlete_id)
);

-- Enable RLS
ALTER TABLE public.coach_recruiting_pipeline ENABLE ROW LEVEL SECURITY;

-- Coaches can manage their own pipeline
CREATE POLICY "Coaches can manage own pipeline"
ON public.coach_recruiting_pipeline
FOR ALL
USING (auth.uid() = coach_id)
WITH CHECK (auth.uid() = coach_id);

-- Coach custom lists for organizing athletes
CREATE TABLE public.coach_athlete_lists (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  coach_id UUID NOT NULL,
  name TEXT NOT NULL,
  description TEXT,
  color TEXT DEFAULT '#3B82F6',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

ALTER TABLE public.coach_athlete_lists ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Coaches can manage own lists"
ON public.coach_athlete_lists
FOR ALL
USING (auth.uid() = coach_id)
WITH CHECK (auth.uid() = coach_id);

-- Athletes in lists (many-to-many)
CREATE TABLE public.coach_list_athletes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  list_id UUID REFERENCES public.coach_athlete_lists(id) ON DELETE CASCADE,
  athlete_id UUID NOT NULL,
  added_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  UNIQUE(list_id, athlete_id)
);

ALTER TABLE public.coach_list_athletes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Coaches can manage list athletes"
ON public.coach_list_athletes
FOR ALL
USING (EXISTS (
  SELECT 1 FROM public.coach_athlete_lists 
  WHERE id = coach_list_athletes.list_id 
  AND coach_id = auth.uid()
))
WITH CHECK (EXISTS (
  SELECT 1 FROM public.coach_athlete_lists 
  WHERE id = coach_list_athletes.list_id 
  AND coach_id = auth.uid()
));

-- Coach scouting notes (per player)
CREATE TABLE public.coach_scouting_notes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  coach_id UUID NOT NULL,
  athlete_id UUID NOT NULL,
  rating INTEGER CHECK (rating >= 1 AND rating <= 5),
  technical_rating INTEGER CHECK (technical_rating >= 1 AND technical_rating <= 5),
  tactical_rating INTEGER CHECK (tactical_rating >= 1 AND tactical_rating <= 5),
  physical_rating INTEGER CHECK (physical_rating >= 1 AND physical_rating <= 5),
  mental_rating INTEGER CHECK (mental_rating >= 1 AND mental_rating <= 5),
  strengths TEXT[],
  weaknesses TEXT[],
  notes TEXT,
  seen_at_showcase TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  UNIQUE(coach_id, athlete_id)
);

ALTER TABLE public.coach_scouting_notes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Coaches can manage own scouting notes"
ON public.coach_scouting_notes
FOR ALL
USING (auth.uid() = coach_id)
WITH CHECK (auth.uid() = coach_id);

-- Coach message templates
CREATE TABLE public.coach_message_templates (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  coach_id UUID NOT NULL,
  title TEXT NOT NULL,
  content TEXT NOT NULL,
  category TEXT DEFAULT 'general',
  is_default BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

ALTER TABLE public.coach_message_templates ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Coaches can manage own templates"
ON public.coach_message_templates
FOR ALL
USING (auth.uid() = coach_id)
WITH CHECK (auth.uid() = coach_id);

-- Coach earnings for mentor services & showcases
CREATE TABLE public.coach_earnings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  coach_id UUID NOT NULL,
  source_type TEXT NOT NULL, -- 'mentor_session' or 'showcase'
  source_id UUID,
  amount_cents INTEGER NOT NULL,
  status TEXT DEFAULT 'pending', -- pending, paid, refunded
  description TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  paid_at TIMESTAMP WITH TIME ZONE
);

ALTER TABLE public.coach_earnings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Coaches can view own earnings"
ON public.coach_earnings
FOR SELECT
USING (auth.uid() = coach_id);

CREATE POLICY "System can insert earnings"
ON public.coach_earnings
FOR INSERT
WITH CHECK (auth.uid() = coach_id);

-- Add swipe tracking for tinder-style interface
CREATE TABLE public.coach_athlete_swipes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  coach_id UUID NOT NULL,
  athlete_id UUID NOT NULL,
  action TEXT NOT NULL, -- 'like', 'pass', 'superlike'
  swiped_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  UNIQUE(coach_id, athlete_id)
);

ALTER TABLE public.coach_athlete_swipes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Coaches can manage own swipes"
ON public.coach_athlete_swipes
FOR ALL
USING (auth.uid() = coach_id)
WITH CHECK (auth.uid() = coach_id);