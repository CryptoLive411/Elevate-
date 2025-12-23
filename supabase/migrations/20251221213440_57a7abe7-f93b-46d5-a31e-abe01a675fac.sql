-- Add thread_type column to threads table for categorizing conversations
ALTER TABLE public.threads 
ADD COLUMN IF NOT EXISTS thread_type TEXT DEFAULT 'direct';

-- Add group-related columns
ALTER TABLE public.threads 
ADD COLUMN IF NOT EXISTS is_group BOOLEAN DEFAULT false;

ALTER TABLE public.threads 
ADD COLUMN IF NOT EXISTS group_name TEXT;

ALTER TABLE public.threads 
ADD COLUMN IF NOT EXISTS group_created_by UUID;

ALTER TABLE public.threads 
ADD COLUMN IF NOT EXISTS group_members UUID[] DEFAULT '{}';

ALTER TABLE public.threads 
ADD COLUMN IF NOT EXISTS linked_athlete_id UUID;

-- Create parent_connections table for parent-to-parent connections
CREATE TABLE IF NOT EXISTS public.parent_connections (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  parent_a_id UUID NOT NULL,
  parent_b_id UUID NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending', -- pending, accepted, declined
  connected_via TEXT, -- 'showcase', 'school', 'manual'
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  accepted_at TIMESTAMP WITH TIME ZONE,
  UNIQUE(parent_a_id, parent_b_id)
);

-- Enable RLS
ALTER TABLE public.parent_connections ENABLE ROW LEVEL SECURITY;

-- RLS policies for parent_connections
CREATE POLICY "Users can view their own connections"
ON public.parent_connections FOR SELECT
USING (parent_a_id = auth.uid() OR parent_b_id = auth.uid());

CREATE POLICY "Users can create connection requests"
ON public.parent_connections FOR INSERT
WITH CHECK (parent_a_id = auth.uid());

CREATE POLICY "Users can update their connection requests"
ON public.parent_connections FOR UPDATE
USING (parent_a_id = auth.uid() OR parent_b_id = auth.uid());

-- Add index for faster queries
CREATE INDEX IF NOT EXISTS idx_threads_type ON public.threads(thread_type);
CREATE INDEX IF NOT EXISTS idx_threads_is_group ON public.threads(is_group);
CREATE INDEX IF NOT EXISTS idx_threads_linked_athlete ON public.threads(linked_athlete_id);
CREATE INDEX IF NOT EXISTS idx_parent_connections_a ON public.parent_connections(parent_a_id);
CREATE INDEX IF NOT EXISTS idx_parent_connections_b ON public.parent_connections(parent_b_id);