-- Drop all problematic policies that cause recursion
DROP POLICY IF EXISTS "Academy staff can manage team coaches" ON public.team_coaches;
DROP POLICY IF EXISTS "Coaches can view their assignments" ON public.team_coaches;
DROP POLICY IF EXISTS "Academy staff can manage rosters" ON public.team_rosters;

-- Ensure the only policies left are simple ones that use the security definer function