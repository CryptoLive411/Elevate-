
-- Add missing RLS policies for tables without them

-- RLS Policies for team_coaches
CREATE POLICY "Academy staff can manage team coaches" ON public.team_coaches
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM academy_teams t 
      JOIN academies a ON t.academy_id = a.id 
      WHERE t.id = team_coaches.team_id AND (a.admin_user_id = auth.uid() OR EXISTS (SELECT 1 FROM academy_staff WHERE academy_id = a.id AND user_id = auth.uid()))
    )
  );

CREATE POLICY "Coaches can view their assignments" ON public.team_coaches
  FOR SELECT USING (coach_id = auth.uid());

-- RLS Policies for session_drills
CREATE POLICY "Session owners can manage drills" ON public.session_drills
  FOR ALL USING (
    EXISTS (SELECT 1 FROM training_sessions WHERE id = session_id AND coach_id = auth.uid())
  );

CREATE POLICY "Anyone can view session drills for public sessions" ON public.session_drills
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM training_sessions WHERE id = session_id AND is_public = true)
  );

-- RLS Policies for payment_plans
CREATE POLICY "Academy admins can manage payment plans" ON public.payment_plans
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM academy_invoices i 
      JOIN academies a ON i.academy_id = a.id 
      WHERE i.id = payment_plans.invoice_id AND a.admin_user_id = auth.uid()
    )
  );

CREATE POLICY "Users can view their payment plans" ON public.payment_plans
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM academy_invoices WHERE id = payment_plans.invoice_id AND (athlete_id = auth.uid() OR parent_id = auth.uid())
    )
  );

-- RLS Policies for financial_aid_applications
CREATE POLICY "Academy admins can manage financial aid" ON public.financial_aid_applications
  FOR ALL USING (
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
  );

CREATE POLICY "Applicants can view their applications" ON public.financial_aid_applications
  FOR SELECT USING (athlete_id = auth.uid() OR parent_id = auth.uid());

CREATE POLICY "Anyone can apply for financial aid" ON public.financial_aid_applications
  FOR INSERT WITH CHECK (athlete_id = auth.uid() OR parent_id = auth.uid());

-- RLS Policies for tryout_evaluations
CREATE POLICY "Evaluators can manage their evaluations" ON public.tryout_evaluations
  FOR ALL USING (evaluator_id = auth.uid());

CREATE POLICY "Academy admins can view all evaluations" ON public.tryout_evaluations
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM tryout_registrations r 
      JOIN academy_tryouts t ON r.tryout_id = t.id 
      JOIN academies a ON t.academy_id = a.id 
      WHERE r.id = tryout_evaluations.registration_id AND a.admin_user_id = auth.uid()
    )
  );

-- RLS Policies for academy_facilities
CREATE POLICY "Academy admins can manage facilities" ON public.academy_facilities
  FOR ALL USING (
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
  );

CREATE POLICY "Staff can view facilities" ON public.academy_facilities
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM academy_staff WHERE academy_id = academy_facilities.academy_id AND user_id = auth.uid())
  );

-- RLS Policies for facility_bookings
CREATE POLICY "Staff can manage bookings" ON public.facility_bookings
  FOR ALL USING (
    booked_by = auth.uid() OR
    EXISTS (
      SELECT 1 FROM academy_facilities f 
      JOIN academies a ON f.academy_id = a.id 
      WHERE f.id = facility_bookings.facility_id AND a.admin_user_id = auth.uid()
    )
  );

CREATE POLICY "Team members can view their bookings" ON public.facility_bookings
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM team_rosters WHERE team_id = facility_bookings.team_id AND athlete_id = auth.uid())
  );
