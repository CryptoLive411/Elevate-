-- Create athlete_achievements table to track unlocked achievements
CREATE TABLE public.athlete_achievements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  achievement_key TEXT NOT NULL,
  unlocked_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(user_id, achievement_key)
);

-- Create athlete_rewards table to track earned rewards
CREATE TABLE public.athlete_rewards (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  reward_key TEXT NOT NULL,
  reward_value TEXT,
  expires_at TIMESTAMP WITH TIME ZONE,
  redeemed_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(user_id, reward_key)
);

-- Enable RLS
ALTER TABLE public.athlete_achievements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.athlete_rewards ENABLE ROW LEVEL SECURITY;

-- RLS policies for athlete_achievements
CREATE POLICY "Users can view own achievements"
ON public.athlete_achievements
FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own achievements"
ON public.athlete_achievements
FOR INSERT
WITH CHECK (auth.uid() = user_id);

-- RLS policies for athlete_rewards
CREATE POLICY "Users can view own rewards"
ON public.athlete_rewards
FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own rewards"
ON public.athlete_rewards
FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own rewards"
ON public.athlete_rewards
FOR UPDATE
USING (auth.uid() = user_id);