-- Drop the problematic recursive policy on academy_staff
DROP POLICY IF EXISTS "Staff can view colleagues" ON public.academy_staff;

-- Create a simpler policy that doesn't cause recursion
-- Staff can view their own record
CREATE POLICY "Staff can view own record"
ON public.academy_staff
FOR SELECT
USING (user_id = auth.uid());

-- Also fix academy_teams policies that may be affected
DROP POLICY IF EXISTS "Team members can view teams" ON public.academy_teams;

-- Academy admins and staff can view teams
CREATE POLICY "Academy members can view teams"
ON public.academy_teams
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM academies 
    WHERE academies.id = academy_teams.academy_id 
    AND academies.admin_user_id = auth.uid()
  )
);

-- Allow authenticated users to insert teams if they are academy admin
DROP POLICY IF EXISTS "Academy admins can manage teams" ON public.academy_teams;

CREATE POLICY "Academy admins can manage teams"
ON public.academy_teams
FOR ALL
USING (
  EXISTS (
    SELECT 1 FROM academies 
    WHERE academies.id = academy_teams.academy_id 
    AND academies.admin_user_id = auth.uid()
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1 FROM academies 
    WHERE academies.id = academy_teams.academy_id 
    AND academies.admin_user_id = auth.uid()
  )
);