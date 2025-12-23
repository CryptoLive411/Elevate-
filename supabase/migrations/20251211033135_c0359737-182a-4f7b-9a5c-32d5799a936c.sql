-- Add user presence tracking
CREATE TABLE IF NOT EXISTS public.user_presence (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  is_online boolean DEFAULT false,
  last_seen_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.user_presence ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can view presence"
ON public.user_presence FOR SELECT USING (true);

CREATE POLICY "Users can update own presence"
ON public.user_presence FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- Enable realtime for presence
ALTER PUBLICATION supabase_realtime ADD TABLE public.user_presence;

-- Add starred messages
CREATE TABLE IF NOT EXISTS public.starred_messages (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  message_id uuid NOT NULL REFERENCES public.messages(id) ON DELETE CASCADE,
  created_at timestamp with time zone DEFAULT now(),
  UNIQUE(user_id, message_id)
);

ALTER TABLE public.starred_messages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own starred messages"
ON public.starred_messages FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- Add conversation tags
ALTER TABLE public.threads 
ADD COLUMN IF NOT EXISTS tags text[] DEFAULT '{}';

-- Add is_minor flag to profiles for safety features
ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS birth_year integer;

-- Function to check if user is minor
CREATE OR REPLACE FUNCTION public.is_user_minor(user_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  user_birth_year integer;
  user_grad_year integer;
BEGIN
  SELECT birth_year, graduation_year INTO user_birth_year, user_grad_year
  FROM profiles WHERE id = user_id;
  
  -- Check birth year first
  IF user_birth_year IS NOT NULL THEN
    RETURN (EXTRACT(YEAR FROM NOW()) - user_birth_year) < 18;
  END IF;
  
  -- Estimate from graduation year (assume 18 at graduation)
  IF user_grad_year IS NOT NULL THEN
    RETURN user_grad_year > EXTRACT(YEAR FROM NOW());
  END IF;
  
  RETURN false;
END;
$$;