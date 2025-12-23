-- Add relationship and access_level to parent_athlete_links if not exists
ALTER TABLE public.parent_athlete_links 
ADD COLUMN IF NOT EXISTS relationship TEXT DEFAULT 'parent',
ADD COLUMN IF NOT EXISTS access_level TEXT DEFAULT 'full';

-- Athlete College Pipeline (for parent tracking, separate from coach pipeline)
CREATE TABLE IF NOT EXISTS public.athlete_college_pipeline (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id UUID NOT NULL,
  college_id UUID REFERENCES public.universities(id) ON DELETE CASCADE,
  college_name TEXT NOT NULL,
  division TEXT,
  status TEXT NOT NULL DEFAULT 'target' CHECK (status IN ('target', 'contacted', 'responded', 'call_scheduled', 'visit', 'offer', 'committed', 'not_interested')),
  last_action_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  next_step TEXT,
  notes TEXT,
  parent_notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Pipeline Activities (interaction log)
CREATE TABLE IF NOT EXISTS public.pipeline_activities (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id UUID NOT NULL,
  pipeline_id UUID REFERENCES public.athlete_college_pipeline(id) ON DELETE CASCADE,
  activity_type TEXT NOT NULL CHECK (activity_type IN ('email', 'call', 'visit', 'message', 'offer', 'update', 'note')),
  summary TEXT NOT NULL,
  created_by UUID NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Scholarship Offers
CREATE TABLE IF NOT EXISTS public.athlete_offers (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id UUID NOT NULL,
  college_id UUID REFERENCES public.universities(id) ON DELETE SET NULL,
  college_name TEXT NOT NULL,
  amount_cents INTEGER,
  offer_type TEXT NOT NULL DEFAULT 'athletic' CHECK (offer_type IN ('athletic', 'academic', 'need', 'other')),
  deadline DATE,
  notes TEXT,
  status TEXT NOT NULL DEFAULT 'received' CHECK (status IN ('received', 'negotiating', 'accepted', 'declined')),
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Parent Tasks
CREATE TABLE IF NOT EXISTS public.parent_tasks (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id UUID NOT NULL,
  created_by UUID NOT NULL,
  assigned_to UUID NOT NULL,
  assigned_role TEXT NOT NULL DEFAULT 'parent' CHECK (assigned_role IN ('parent', 'athlete', 'venture')),
  title TEXT NOT NULL,
  description TEXT,
  due_at TIMESTAMP WITH TIME ZONE,
  status TEXT NOT NULL DEFAULT 'todo' CHECK (status IN ('todo', 'in_progress', 'done')),
  priority TEXT NOT NULL DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high')),
  attachments TEXT[],
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  completed_at TIMESTAMP WITH TIME ZONE
);

-- Task Comments
CREATE TABLE IF NOT EXISTS public.parent_task_comments (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  task_id UUID NOT NULL REFERENCES public.parent_tasks(id) ON DELETE CASCADE,
  user_id UUID NOT NULL,
  comment TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Conversation Settings (for mute/archive)
CREATE TABLE IF NOT EXISTS public.conversation_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  conversation_id UUID NOT NULL,
  user_id UUID NOT NULL,
  muted BOOLEAN DEFAULT false,
  archived BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(conversation_id, user_id)
);

-- Enable RLS on all new tables
ALTER TABLE public.athlete_college_pipeline ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pipeline_activities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.athlete_offers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parent_tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parent_task_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversation_settings ENABLE ROW LEVEL SECURITY;

-- RLS Policies for athlete_college_pipeline
CREATE POLICY "Athletes can manage their own pipeline" ON public.athlete_college_pipeline
FOR ALL USING (auth.uid() = athlete_id);

CREATE POLICY "Parents can view linked athlete pipeline" ON public.athlete_college_pipeline
FOR SELECT USING (
  EXISTS (
    SELECT 1 FROM public.parent_athlete_links 
    WHERE parent_user_id = auth.uid() 
    AND athlete_user_id = athlete_id 
    AND status = 'active'
  )
);

CREATE POLICY "Parents can update linked athlete pipeline" ON public.athlete_college_pipeline
FOR UPDATE USING (
  EXISTS (
    SELECT 1 FROM public.parent_athlete_links 
    WHERE parent_user_id = auth.uid() 
    AND athlete_user_id = athlete_id 
    AND status = 'active'
    AND access_level = 'full'
  )
);

-- RLS Policies for pipeline_activities
CREATE POLICY "Athletes can manage their activities" ON public.pipeline_activities
FOR ALL USING (auth.uid() = athlete_id);

CREATE POLICY "Parents can view linked athlete activities" ON public.pipeline_activities
FOR SELECT USING (
  EXISTS (
    SELECT 1 FROM public.parent_athlete_links 
    WHERE parent_user_id = auth.uid() 
    AND athlete_user_id = athlete_id 
    AND status = 'active'
  )
);

CREATE POLICY "Parents can insert activities for linked athlete" ON public.pipeline_activities
FOR INSERT WITH CHECK (
  EXISTS (
    SELECT 1 FROM public.parent_athlete_links 
    WHERE parent_user_id = auth.uid() 
    AND athlete_user_id = athlete_id 
    AND status = 'active'
  )
);

-- RLS Policies for athlete_offers
CREATE POLICY "Athletes can manage their offers" ON public.athlete_offers
FOR ALL USING (auth.uid() = athlete_id);

CREATE POLICY "Parents can view linked athlete offers" ON public.athlete_offers
FOR SELECT USING (
  EXISTS (
    SELECT 1 FROM public.parent_athlete_links 
    WHERE parent_user_id = auth.uid() 
    AND athlete_user_id = athlete_id 
    AND status = 'active'
  )
);

CREATE POLICY "Parents can manage linked athlete offers" ON public.athlete_offers
FOR ALL USING (
  EXISTS (
    SELECT 1 FROM public.parent_athlete_links 
    WHERE parent_user_id = auth.uid() 
    AND athlete_user_id = athlete_id 
    AND status = 'active'
    AND access_level = 'full'
  )
);

-- RLS Policies for parent_tasks
CREATE POLICY "Users can view tasks they created or are assigned to" ON public.parent_tasks
FOR SELECT USING (auth.uid() = created_by OR auth.uid() = assigned_to OR auth.uid() = athlete_id);

CREATE POLICY "Users can create tasks for linked athletes" ON public.parent_tasks
FOR INSERT WITH CHECK (
  auth.uid() = athlete_id OR
  EXISTS (
    SELECT 1 FROM public.parent_athlete_links 
    WHERE parent_user_id = auth.uid() 
    AND athlete_user_id = athlete_id 
    AND status = 'active'
  )
);

CREATE POLICY "Users can update tasks they created or are assigned to" ON public.parent_tasks
FOR UPDATE USING (auth.uid() = created_by OR auth.uid() = assigned_to OR auth.uid() = athlete_id);

-- RLS Policies for parent_task_comments
CREATE POLICY "Users can view comments on accessible tasks" ON public.parent_task_comments
FOR SELECT USING (
  EXISTS (
    SELECT 1 FROM public.parent_tasks 
    WHERE id = task_id 
    AND (created_by = auth.uid() OR assigned_to = auth.uid() OR athlete_id = auth.uid())
  )
);

CREATE POLICY "Users can add comments to accessible tasks" ON public.parent_task_comments
FOR INSERT WITH CHECK (
  auth.uid() = user_id AND
  EXISTS (
    SELECT 1 FROM public.parent_tasks 
    WHERE id = task_id 
    AND (created_by = auth.uid() OR assigned_to = auth.uid() OR athlete_id = auth.uid())
  )
);

-- RLS Policies for conversation_settings
CREATE POLICY "Users can manage their own conversation settings" ON public.conversation_settings
FOR ALL USING (auth.uid() = user_id);

-- Indexes for performance
CREATE INDEX IF NOT EXISTS idx_athlete_pipeline_athlete ON public.athlete_college_pipeline(athlete_id);
CREATE INDEX IF NOT EXISTS idx_athlete_pipeline_status ON public.athlete_college_pipeline(status);
CREATE INDEX IF NOT EXISTS idx_pipeline_activities_athlete ON public.pipeline_activities(athlete_id);
CREATE INDEX IF NOT EXISTS idx_athlete_offers_athlete ON public.athlete_offers(athlete_id);
CREATE INDEX IF NOT EXISTS idx_parent_tasks_athlete ON public.parent_tasks(athlete_id);
CREATE INDEX IF NOT EXISTS idx_parent_tasks_assigned ON public.parent_tasks(assigned_to);
CREATE INDEX IF NOT EXISTS idx_parent_tasks_due ON public.parent_tasks(due_at);