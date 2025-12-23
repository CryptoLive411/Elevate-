-- Create security definer function to check if user is academy admin
CREATE OR REPLACE FUNCTION public.is_academy_admin(_user_id uuid, _academy_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.academies
    WHERE id = _academy_id
      AND admin_user_id = _user_id
  )
$$;

-- Drop all existing policies on academy_teams
DROP POLICY IF EXISTS "Academy admins can manage teams" ON public.academy_teams;
DROP POLICY IF EXISTS "Academy members can view teams" ON public.academy_teams;
DROP POLICY IF EXISTS "Team members can view their teams" ON public.academy_teams;

-- Create simple non-recursive policy for academy_teams
CREATE POLICY "Academy admins can manage teams"
ON public.academy_teams
FOR ALL
USING (public.is_academy_admin(auth.uid(), academy_id))
WITH CHECK (public.is_academy_admin(auth.uid(), academy_id));

-- Fix team_rosters policies
DROP POLICY IF EXISTS "Athletes can view their roster entry" ON public.team_rosters;
DROP POLICY IF EXISTS "Academy admins can manage rosters" ON public.team_rosters;

CREATE POLICY "Athletes can view their roster entry"
ON public.team_rosters
FOR SELECT
USING (athlete_id = auth.uid());

CREATE POLICY "Academy admins can manage rosters"
ON public.team_rosters
FOR ALL
USING (
  EXISTS (
    SELECT 1 FROM public.academy_teams t
    WHERE t.id = team_rosters.team_id 
    AND public.is_academy_admin(auth.uid(), t.academy_id)
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1 FROM public.academy_teams t
    WHERE t.id = team_rosters.team_id 
    AND public.is_academy_admin(auth.uid(), t.academy_id)
  )
);

-- Fix team_coaches policies
DROP POLICY IF EXISTS "Coaches can view own assignments" ON public.team_coaches;
DROP POLICY IF EXISTS "Academy admins can manage team coaches" ON public.team_coaches;

CREATE POLICY "Coaches can view own assignments"
ON public.team_coaches
FOR SELECT
USING (coach_id = auth.uid());

CREATE POLICY "Academy admins can manage team coaches"
ON public.team_coaches
FOR ALL
USING (
  EXISTS (
    SELECT 1 FROM public.academy_teams t
    WHERE t.id = team_coaches.team_id 
    AND public.is_academy_admin(auth.uid(), t.academy_id)
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1 FROM public.academy_teams t
    WHERE t.id = team_coaches.team_id 
    AND public.is_academy_admin(auth.uid(), t.academy_id)
  )
);