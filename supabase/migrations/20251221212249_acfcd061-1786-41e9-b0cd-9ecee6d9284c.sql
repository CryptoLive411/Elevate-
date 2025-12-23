-- Add permissions JSONB column to parent_athlete_links for granular permissions
ALTER TABLE public.parent_athlete_links 
ADD COLUMN IF NOT EXISTS permissions JSONB DEFAULT '{
  "view_profile": true,
  "view_tasks": true,
  "create_tasks": true,
  "view_colleges": true,
  "add_colleges": false,
  "view_documents": true,
  "upload_documents": true,
  "view_coach_messages": false,
  "request_coach_messaging": false,
  "message_coaches": false,
  "join_group_chats": false
}'::jsonb;

-- Add task_type column to parent_tasks
ALTER TABLE public.parent_tasks 
ADD COLUMN IF NOT EXISTS task_type TEXT DEFAULT 'general';

-- Add linked_college_id column to parent_tasks
ALTER TABLE public.parent_tasks 
ADD COLUMN IF NOT EXISTS linked_college_id UUID REFERENCES public.universities(id);

-- Add visibility column to parent_documents
ALTER TABLE public.parent_documents 
ADD COLUMN IF NOT EXISTS visibility TEXT DEFAULT 'private';

-- Create approval_requests table for parent-athlete approval workflows
CREATE TABLE IF NOT EXISTS public.approval_requests (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  request_type TEXT NOT NULL, -- 'coach_message_access', 'join_group', 'share_documents'
  athlete_id UUID NOT NULL,
  requested_by_user_id UUID NOT NULL,
  target_id UUID, -- coach id or group id depending on type
  target_name TEXT, -- display name for the target
  status TEXT NOT NULL DEFAULT 'pending', -- 'pending', 'approved', 'declined'
  message TEXT, -- optional message from requester
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  resolved_at TIMESTAMP WITH TIME ZONE,
  resolved_by UUID
);

-- Create activity_log table for audit trail
CREATE TABLE IF NOT EXISTS public.activity_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id UUID,
  action_type TEXT NOT NULL,
  actor_user_id UUID NOT NULL,
  actor_role TEXT,
  description TEXT,
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create task_templates table for recruiting templates
CREATE TABLE IF NOT EXISTS public.task_templates (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  category TEXT NOT NULL DEFAULT 'general', -- 'recruiting', 'documents', 'training', 'admin'
  tasks JSONB NOT NULL DEFAULT '[]'::jsonb, -- array of task definitions
  is_system BOOLEAN DEFAULT false, -- system templates vs user-created
  created_by UUID,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Add indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_approval_requests_athlete ON public.approval_requests(athlete_id);
CREATE INDEX IF NOT EXISTS idx_approval_requests_requester ON public.approval_requests(requested_by_user_id);
CREATE INDEX IF NOT EXISTS idx_approval_requests_status ON public.approval_requests(status);
CREATE INDEX IF NOT EXISTS idx_activity_log_athlete ON public.activity_log(athlete_id);
CREATE INDEX IF NOT EXISTS idx_activity_log_actor ON public.activity_log(actor_user_id);
CREATE INDEX IF NOT EXISTS idx_parent_tasks_type ON public.parent_tasks(task_type);

-- Enable RLS on new tables
ALTER TABLE public.approval_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.activity_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.task_templates ENABLE ROW LEVEL SECURITY;

-- RLS policies for approval_requests
CREATE POLICY "Athletes can view their approval requests"
ON public.approval_requests FOR SELECT
USING (athlete_id = auth.uid());

CREATE POLICY "Parents can view their sent approval requests"
ON public.approval_requests FOR SELECT
USING (requested_by_user_id = auth.uid());

CREATE POLICY "Parents can create approval requests"
ON public.approval_requests FOR INSERT
WITH CHECK (requested_by_user_id = auth.uid());

CREATE POLICY "Athletes can update their approval requests"
ON public.approval_requests FOR UPDATE
USING (athlete_id = auth.uid());

-- RLS policies for activity_log
CREATE POLICY "Users can view activity for linked athletes"
ON public.activity_log FOR SELECT
USING (
  actor_user_id = auth.uid() 
  OR athlete_id = auth.uid()
  OR EXISTS (
    SELECT 1 FROM public.parent_athlete_links 
    WHERE parent_user_id = auth.uid() 
    AND athlete_user_id = activity_log.athlete_id 
    AND status = 'active'
  )
);

CREATE POLICY "Users can create activity logs"
ON public.activity_log FOR INSERT
WITH CHECK (actor_user_id = auth.uid());

-- RLS policies for task_templates
CREATE POLICY "Anyone can view system templates"
ON public.task_templates FOR SELECT
USING (is_system = true OR created_by = auth.uid());

CREATE POLICY "Users can create their own templates"
ON public.task_templates FOR INSERT
WITH CHECK (created_by = auth.uid());

CREATE POLICY "Users can update their own templates"
ON public.task_templates FOR UPDATE
USING (created_by = auth.uid() AND is_system = false);

-- Insert system task templates
INSERT INTO public.task_templates (name, description, category, is_system, tasks) VALUES
('Weekly Recruiting Checklist', 'Essential weekly tasks for staying on track with recruiting', 'recruiting', true, '[
  {"title": "Review new coach views on profile", "priority": "high"},
  {"title": "Send 3 outreach emails to target schools", "priority": "high"},
  {"title": "Update highlight reel if needed", "priority": "medium"},
  {"title": "Check for showcase deadlines", "priority": "medium"},
  {"title": "Review and respond to any coach messages", "priority": "high"}
]'::jsonb),
('College Application Deadlines', 'Track important application deadlines', 'admin', true, '[
  {"title": "Submit NCAA Eligibility Center registration", "priority": "high"},
  {"title": "Request official transcripts", "priority": "high"},
  {"title": "Complete FAFSA application", "priority": "high"},
  {"title": "Submit SAT/ACT scores to schools", "priority": "high"},
  {"title": "Complete early action applications", "priority": "high"}
]'::jsonb),
('Highlight Video Update', 'Tasks for creating/updating highlight video', 'training', true, '[
  {"title": "Gather best game footage from recent games", "priority": "high"},
  {"title": "Select 8-12 best clips showing skills", "priority": "high"},
  {"title": "Edit video with player info overlay", "priority": "medium"},
  {"title": "Upload to YouTube/Hudl", "priority": "medium"},
  {"title": "Update profile with new highlight link", "priority": "high"}
]'::jsonb),
('Document Preparation', 'Collect and organize all recruiting documents', 'documents', true, '[
  {"title": "Get official high school transcript", "priority": "high"},
  {"title": "Obtain standardized test scores", "priority": "high"},
  {"title": "Prepare athletic resume", "priority": "medium"},
  {"title": "Collect coach recommendation letters", "priority": "medium"},
  {"title": "Update passport if international travel possible", "priority": "low"}
]'::jsonb)
ON CONFLICT DO NOTHING;