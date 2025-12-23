-- Create table to track reel/video views for smart filtering
CREATE TABLE public.reel_views (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  post_id UUID NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
  author_sport TEXT,
  author_position TEXT,
  watch_duration_seconds INTEGER DEFAULT 0,
  completed BOOLEAN DEFAULT false,
  viewed_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.reel_views ENABLE ROW LEVEL SECURITY;

-- Users can insert their own views
CREATE POLICY "Users can insert their own reel views" 
ON public.reel_views 
FOR INSERT 
WITH CHECK (auth.uid() = user_id);

-- Users can view their own viewing history
CREATE POLICY "Users can view their own reel views" 
ON public.reel_views 
FOR SELECT 
USING (auth.uid() = user_id);

-- Create index for fast lookups
CREATE INDEX idx_reel_views_user_id ON public.reel_views(user_id);
CREATE INDEX idx_reel_views_user_sport ON public.reel_views(user_id, author_sport);