-- Drop all existing policies on team_rosters to avoid conflicts
DROP POLICY IF EXISTS "Athletes can view their roster entry" ON public.team_rosters;
DROP POLICY IF EXISTS "Academy admins can manage rosters" ON public.team_rosters;

-- Recreate clean policies for team_rosters
CREATE POLICY "Athletes can view their roster entry"
ON public.team_rosters
FOR SELECT
USING (athlete_id = auth.uid());

CREATE POLICY "Academy admins can manage rosters"
ON public.team_rosters
FOR ALL
USING (
  EXISTS (
    SELECT 1 FROM academy_teams t
    JOIN academies a ON a.id = t.academy_id
    WHERE t.id = team_rosters.team_id 
    AND a.admin_user_id = auth.uid()
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1 FROM academy_teams t
    JOIN academies a ON a.id = t.academy_id
    WHERE t.id = team_rosters.team_id 
    AND a.admin_user_id = auth.uid()
  )
);

-- Drop all existing policies on team_coaches to avoid conflicts  
DROP POLICY IF EXISTS "Coaches can view own assignments" ON public.team_coaches;
DROP POLICY IF EXISTS "Academy admins can manage team coaches" ON public.team_coaches;

-- Recreate clean policies for team_coaches
CREATE POLICY "Coaches can view own assignments"
ON public.team_coaches
FOR SELECT
USING (coach_id = auth.uid());

CREATE POLICY "Academy admins can manage team coaches"
ON public.team_coaches
FOR ALL
USING (
  EXISTS (
    SELECT 1 FROM academy_teams t
    JOIN academies a ON a.id = t.academy_id
    WHERE t.id = team_coaches.team_id 
    AND a.admin_user_id = auth.uid()
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1 FROM academy_teams t
    JOIN academies a ON a.id = t.academy_id
    WHERE t.id = team_coaches.team_id 
    AND a.admin_user_id = auth.uid()
  )
);