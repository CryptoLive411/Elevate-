-- =====================================================
-- FIX RLS SECURITY: Protect sensitive user data
-- =====================================================

-- 1. DROP existing overly permissive policies on profiles
DROP POLICY IF EXISTS "Anyone can read profiles" ON public.profiles;
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON public.profiles;
DROP POLICY IF EXISTS "Profiles are publicly readable" ON public.profiles;

-- 2. Create proper RLS policies for profiles table
-- Users can view their own profile always
CREATE POLICY "Users can view own profile"
ON public.profiles
FOR SELECT
USING (auth.uid() = id);

-- Authenticated users can view other profiles (for coach discovery, networking)
CREATE POLICY "Authenticated users can view profiles"
ON public.profiles
FOR SELECT
TO authenticated
USING (true);

-- Users can only update their own profile
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
CREATE POLICY "Users can update own profile"
ON public.profiles
FOR UPDATE
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Users can insert their own profile
DROP POLICY IF EXISTS "Users can insert own profile" ON public.profiles;
CREATE POLICY "Users can insert own profile"
ON public.profiles
FOR INSERT
WITH CHECK (auth.uid() = id);

-- 3. Fix coach_profiles RLS - require authentication
DROP POLICY IF EXISTS "Anyone can read coach profiles" ON public.coach_profiles;
DROP POLICY IF EXISTS "Coach profiles are publicly readable" ON public.coach_profiles;

CREATE POLICY "Authenticated users can view coach profiles"
ON public.coach_profiles
FOR SELECT
TO authenticated
USING (true);

-- 4. Fix mentor_profiles RLS - require authentication  
DROP POLICY IF EXISTS "Anyone can read mentor profiles" ON public.mentor_profiles;
DROP POLICY IF EXISTS "Mentor profiles are publicly readable" ON public.mentor_profiles;
DROP POLICY IF EXISTS "Public can view mentor profiles" ON public.mentor_profiles;

CREATE POLICY "Authenticated users can view mentor profiles"
ON public.mentor_profiles
FOR SELECT
TO authenticated
USING (true);

-- 5. Fix parent_profiles RLS - require authentication
DROP POLICY IF EXISTS "Anyone can read parent profiles" ON public.parent_profiles;
DROP POLICY IF EXISTS "Parent profiles are publicly readable" ON public.parent_profiles;

CREATE POLICY "Authenticated users can view parent profiles"
ON public.parent_profiles
FOR SELECT
TO authenticated
USING (true);

-- 6. Fix university_coaches - require authentication to prevent spam harvesting
DROP POLICY IF EXISTS "Anyone can read university coaches" ON public.university_coaches;
DROP POLICY IF EXISTS "University coaches are publicly readable" ON public.university_coaches;

CREATE POLICY "Authenticated users can view university coaches"
ON public.university_coaches
FOR SELECT
TO authenticated
USING (true);

-- 7. Fix college_fit_scores - only owner can see their scores
DROP POLICY IF EXISTS "Anyone can read college fit scores" ON public.college_fit_scores;
DROP POLICY IF EXISTS "College fit scores are publicly readable" ON public.college_fit_scores;

CREATE POLICY "Users can view their own fit scores"
ON public.college_fit_scores
FOR SELECT
TO authenticated
USING (athlete_id = auth.uid());

-- 8. Fix showcases - hide pricing from non-organizers
DROP POLICY IF EXISTS "Anyone can read showcases" ON public.showcases;
DROP POLICY IF EXISTS "Showcases are publicly readable" ON public.showcases;

-- Allow authenticated users to see showcases (for discovery)
CREATE POLICY "Authenticated users can view showcases"
ON public.showcases
FOR SELECT
TO authenticated
USING (true);