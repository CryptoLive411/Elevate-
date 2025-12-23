
-- Academy Teams table
CREATE TABLE public.academy_teams (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID NOT NULL REFERENCES public.academies(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  age_group TEXT, -- U13, U15, U17, U19, etc.
  gender TEXT DEFAULT 'mixed', -- boys, girls, mixed
  team_type TEXT DEFAULT 'development', -- elite, development, recreational
  season TEXT,
  head_coach_id UUID,
  assistant_coach_ids UUID[] DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Team Rosters (linking athletes to teams)
CREATE TABLE public.team_rosters (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  team_id UUID NOT NULL REFERENCES public.academy_teams(id) ON DELETE CASCADE,
  athlete_id UUID NOT NULL,
  jersey_number INTEGER,
  position TEXT,
  role TEXT DEFAULT 'player', -- captain, vice-captain, player
  medical_notes TEXT,
  emergency_contact TEXT,
  emergency_phone TEXT,
  joined_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  status TEXT DEFAULT 'active' -- active, injured, suspended, inactive
);

-- Team Coaches
CREATE TABLE public.team_coaches (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  team_id UUID NOT NULL REFERENCES public.academy_teams(id) ON DELETE CASCADE,
  coach_id UUID NOT NULL,
  role TEXT DEFAULT 'assistant', -- head, assistant, goalkeeper, fitness
  permissions JSONB DEFAULT '{}',
  joined_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Calendar Events
CREATE TABLE public.academy_events (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID NOT NULL REFERENCES public.academies(id) ON DELETE CASCADE,
  team_id UUID REFERENCES public.academy_teams(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  event_type TEXT NOT NULL, -- training, match, showcase, tournament, meeting, tryout
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE NOT NULL,
  location TEXT,
  facility_id UUID,
  is_recurring BOOLEAN DEFAULT false,
  recurrence_rule TEXT, -- RRULE format
  max_attendees INTEGER,
  is_mandatory BOOLEAN DEFAULT false,
  notes TEXT,
  created_by UUID NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Attendance Tracking
CREATE TABLE public.event_attendance (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  event_id UUID NOT NULL REFERENCES public.academy_events(id) ON DELETE CASCADE,
  athlete_id UUID NOT NULL,
  status TEXT DEFAULT 'pending', -- pending, confirmed, declined, attended, absent, late
  responded_at TIMESTAMP WITH TIME ZONE,
  check_in_time TIMESTAMP WITH TIME ZONE,
  check_out_time TIMESTAMP WITH TIME ZONE,
  notes TEXT,
  excused BOOLEAN DEFAULT false,
  excuse_reason TEXT
);

-- Player Development Evaluations
CREATE TABLE public.player_evaluations (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  athlete_id UUID NOT NULL,
  evaluator_id UUID NOT NULL,
  team_id UUID REFERENCES public.academy_teams(id),
  academy_id UUID REFERENCES public.academies(id),
  evaluation_date DATE NOT NULL DEFAULT CURRENT_DATE,
  evaluation_type TEXT DEFAULT 'monthly', -- weekly, monthly, quarterly, annual
  technical_rating INTEGER CHECK (technical_rating >= 1 AND technical_rating <= 10),
  tactical_rating INTEGER CHECK (tactical_rating >= 1 AND tactical_rating <= 10),
  physical_rating INTEGER CHECK (physical_rating >= 1 AND physical_rating <= 10),
  mental_rating INTEGER CHECK (mental_rating >= 1 AND mental_rating <= 10),
  strengths TEXT[],
  areas_for_improvement TEXT[],
  goals TEXT[],
  coach_notes TEXT,
  overall_rating INTEGER CHECK (overall_rating >= 1 AND overall_rating <= 10),
  is_visible_to_player BOOLEAN DEFAULT true,
  is_visible_to_parent BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Training Sessions/Drills Library
CREATE TABLE public.training_sessions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID REFERENCES public.academies(id) ON DELETE CASCADE,
  coach_id UUID NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  objectives TEXT[],
  duration_minutes INTEGER,
  intensity_level TEXT, -- low, medium, high
  age_groups TEXT[], -- U13, U15, etc.
  category TEXT, -- technical, tactical, physical, warmup, cooldown
  equipment_needed TEXT[],
  diagram_url TEXT,
  video_url TEXT,
  is_template BOOLEAN DEFAULT false,
  is_public BOOLEAN DEFAULT false,
  times_used INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Drill Library
CREATE TABLE public.drill_library (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID REFERENCES public.academies(id),
  coach_id UUID NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  category TEXT NOT NULL, -- passing, shooting, dribbling, defending, goalkeeping, fitness
  difficulty TEXT, -- beginner, intermediate, advanced
  duration_minutes INTEGER,
  players_required INTEGER,
  equipment TEXT[],
  setup_instructions TEXT,
  coaching_points TEXT[],
  variations TEXT[],
  diagram_url TEXT,
  video_url TEXT,
  is_public BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Session Drills (linking drills to sessions)
CREATE TABLE public.session_drills (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  session_id UUID NOT NULL REFERENCES public.training_sessions(id) ON DELETE CASCADE,
  drill_id UUID NOT NULL REFERENCES public.drill_library(id) ON DELETE CASCADE,
  order_index INTEGER NOT NULL,
  duration_minutes INTEGER,
  notes TEXT
);

-- Academy Communication
CREATE TABLE public.academy_messages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID REFERENCES public.academies(id) ON DELETE CASCADE,
  team_id UUID REFERENCES public.academy_teams(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL,
  message_type TEXT DEFAULT 'announcement', -- announcement, chat, alert, emergency
  title TEXT,
  content TEXT NOT NULL,
  attachments TEXT[],
  is_pinned BOOLEAN DEFAULT false,
  priority TEXT DEFAULT 'normal', -- low, normal, high, urgent
  target_audience TEXT DEFAULT 'all', -- all, players, parents, coaches
  read_by UUID[] DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Group Chats
CREATE TABLE public.academy_group_chats (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID REFERENCES public.academies(id) ON DELETE CASCADE,
  team_id UUID REFERENCES public.academy_teams(id),
  name TEXT NOT NULL,
  description TEXT,
  chat_type TEXT DEFAULT 'team', -- team, position, coaches, parents, custom
  members UUID[] NOT NULL,
  admins UUID[] NOT NULL,
  created_by UUID NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Group Chat Messages
CREATE TABLE public.group_chat_messages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  chat_id UUID NOT NULL REFERENCES public.academy_group_chats(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL,
  content TEXT,
  message_type TEXT DEFAULT 'text', -- text, voice, file, image
  file_url TEXT,
  reply_to_id UUID REFERENCES public.group_chat_messages(id),
  reactions JSONB DEFAULT '{}',
  read_by UUID[] DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Academy Payments/Invoices
CREATE TABLE public.academy_invoices (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID NOT NULL REFERENCES public.academies(id) ON DELETE CASCADE,
  athlete_id UUID NOT NULL,
  parent_id UUID,
  invoice_number TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  amount_cents INTEGER NOT NULL,
  due_date DATE NOT NULL,
  status TEXT DEFAULT 'pending', -- pending, paid, overdue, cancelled, partial
  paid_amount_cents INTEGER DEFAULT 0,
  paid_at TIMESTAMP WITH TIME ZONE,
  payment_method TEXT,
  stripe_payment_intent TEXT,
  discount_code TEXT,
  discount_amount_cents INTEGER DEFAULT 0,
  is_recurring BOOLEAN DEFAULT false,
  recurrence_interval TEXT, -- monthly, quarterly, annually
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Payment Plans
CREATE TABLE public.payment_plans (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  invoice_id UUID NOT NULL REFERENCES public.academy_invoices(id) ON DELETE CASCADE,
  installment_number INTEGER NOT NULL,
  amount_cents INTEGER NOT NULL,
  due_date DATE NOT NULL,
  status TEXT DEFAULT 'pending', -- pending, paid, overdue
  paid_at TIMESTAMP WITH TIME ZONE,
  stripe_payment_intent TEXT
);

-- Scholarship/Financial Aid
CREATE TABLE public.financial_aid_applications (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID NOT NULL REFERENCES public.academies(id) ON DELETE CASCADE,
  athlete_id UUID NOT NULL,
  parent_id UUID,
  application_type TEXT DEFAULT 'scholarship', -- scholarship, financial_aid, discount
  reason TEXT,
  requested_amount_cents INTEGER,
  approved_amount_cents INTEGER,
  status TEXT DEFAULT 'pending', -- pending, approved, denied, partial
  reviewed_by UUID,
  reviewed_at TIMESTAMP WITH TIME ZONE,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Tryout Management
CREATE TABLE public.academy_tryouts (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID NOT NULL REFERENCES public.academies(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  age_groups TEXT[],
  gender TEXT,
  tryout_date DATE NOT NULL,
  start_time TIME,
  end_time TIME,
  location TEXT,
  max_participants INTEGER,
  registration_deadline DATE,
  fee_cents INTEGER DEFAULT 0,
  requirements TEXT[],
  what_to_bring TEXT[],
  status TEXT DEFAULT 'upcoming', -- upcoming, in_progress, completed, cancelled
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Tryout Registrations
CREATE TABLE public.tryout_registrations (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  tryout_id UUID NOT NULL REFERENCES public.academy_tryouts(id) ON DELETE CASCADE,
  athlete_id UUID,
  parent_email TEXT,
  athlete_name TEXT NOT NULL,
  athlete_dob DATE,
  position TEXT,
  current_team TEXT,
  experience_years INTEGER,
  status TEXT DEFAULT 'registered', -- registered, checked_in, evaluated, selected, not_selected
  payment_status TEXT DEFAULT 'pending',
  stripe_payment_intent TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Tryout Evaluations
CREATE TABLE public.tryout_evaluations (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  registration_id UUID NOT NULL REFERENCES public.tryout_registrations(id) ON DELETE CASCADE,
  evaluator_id UUID NOT NULL,
  technical_score INTEGER CHECK (technical_score >= 1 AND technical_score <= 10),
  tactical_score INTEGER CHECK (tactical_score >= 1 AND tactical_score <= 10),
  physical_score INTEGER CHECK (physical_score >= 1 AND physical_score <= 10),
  attitude_score INTEGER CHECK (attitude_score >= 1 AND attitude_score <= 10),
  overall_score INTEGER CHECK (overall_score >= 1 AND overall_score <= 10),
  notes TEXT,
  recommendation TEXT, -- strong_yes, yes, maybe, no
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Facilities
CREATE TABLE public.academy_facilities (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID NOT NULL REFERENCES public.academies(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  address TEXT,
  facility_type TEXT, -- field, indoor, gym, pool
  capacity INTEGER,
  amenities TEXT[],
  booking_rules TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Facility Bookings
CREATE TABLE public.facility_bookings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  facility_id UUID NOT NULL REFERENCES public.academy_facilities(id) ON DELETE CASCADE,
  event_id UUID REFERENCES public.academy_events(id),
  team_id UUID REFERENCES public.academy_teams(id),
  booked_by UUID NOT NULL,
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE NOT NULL,
  purpose TEXT,
  status TEXT DEFAULT 'confirmed', -- pending, confirmed, cancelled
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Academy Staff
CREATE TABLE public.academy_staff (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID NOT NULL REFERENCES public.academies(id) ON DELETE CASCADE,
  user_id UUID NOT NULL,
  role TEXT NOT NULL, -- admin, coach, trainer, medical, coordinator
  title TEXT,
  permissions JSONB DEFAULT '{}',
  is_verified BOOLEAN DEFAULT false,
  background_check_status TEXT, -- pending, verified, expired
  background_check_date DATE,
  certifications TEXT[],
  hire_date DATE,
  status TEXT DEFAULT 'active',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Academy Media/Gallery
CREATE TABLE public.academy_media (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID NOT NULL REFERENCES public.academies(id) ON DELETE CASCADE,
  team_id UUID REFERENCES public.academy_teams(id),
  uploaded_by UUID NOT NULL,
  media_type TEXT NOT NULL, -- photo, video, document
  title TEXT,
  description TEXT,
  file_url TEXT NOT NULL,
  thumbnail_url TEXT,
  is_public BOOLEAN DEFAULT false,
  tags TEXT[],
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Academy Public Profile Settings
CREATE TABLE public.academy_public_profiles (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  academy_id UUID NOT NULL REFERENCES public.academies(id) ON DELETE CASCADE UNIQUE,
  slug TEXT UNIQUE,
  tagline TEXT,
  about TEXT,
  programs_offered TEXT[],
  achievements TEXT[],
  success_stories JSONB DEFAULT '[]',
  college_commits JSONB DEFAULT '[]',
  contact_email TEXT,
  contact_phone TEXT,
  social_links JSONB DEFAULT '{}',
  banner_url TEXT,
  gallery_urls TEXT[],
  is_published BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Enable RLS on all tables
ALTER TABLE public.academy_teams ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.team_rosters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.team_coaches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academy_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_attendance ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.player_evaluations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.training_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.drill_library ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.session_drills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academy_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academy_group_chats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.group_chat_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academy_invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.financial_aid_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academy_tryouts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tryout_registrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tryout_evaluations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academy_facilities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.facility_bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academy_staff ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academy_media ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academy_public_profiles ENABLE ROW LEVEL SECURITY;

-- RLS Policies for academy_teams
CREATE POLICY "Academy admins can manage teams" ON public.academy_teams
  FOR ALL USING (
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
    OR EXISTS (SELECT 1 FROM academy_staff WHERE academy_id = academy_teams.academy_id AND user_id = auth.uid() AND role IN ('admin', 'coach'))
  );

CREATE POLICY "Team members can view their teams" ON public.academy_teams
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM team_rosters WHERE team_id = academy_teams.id AND athlete_id = auth.uid())
    OR EXISTS (SELECT 1 FROM team_coaches WHERE team_id = academy_teams.id AND coach_id = auth.uid())
  );

-- RLS Policies for team_rosters
CREATE POLICY "Academy staff can manage rosters" ON public.team_rosters
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM academy_teams t 
      JOIN academies a ON t.academy_id = a.id 
      WHERE t.id = team_rosters.team_id AND (a.admin_user_id = auth.uid() OR EXISTS (SELECT 1 FROM academy_staff WHERE academy_id = a.id AND user_id = auth.uid()))
    )
  );

CREATE POLICY "Athletes can view their roster entry" ON public.team_rosters
  FOR SELECT USING (athlete_id = auth.uid());

-- RLS Policies for academy_events
CREATE POLICY "Academy staff can manage events" ON public.academy_events
  FOR ALL USING (
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
    OR EXISTS (SELECT 1 FROM academy_staff WHERE academy_id = academy_events.academy_id AND user_id = auth.uid())
  );

CREATE POLICY "Team members can view team events" ON public.academy_events
  FOR SELECT USING (
    team_id IS NULL OR
    EXISTS (SELECT 1 FROM team_rosters WHERE team_id = academy_events.team_id AND athlete_id = auth.uid())
    OR EXISTS (SELECT 1 FROM team_coaches WHERE team_id = academy_events.team_id AND coach_id = auth.uid())
  );

-- RLS Policies for event_attendance
CREATE POLICY "Staff can manage attendance" ON public.event_attendance
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM academy_events e 
      JOIN academies a ON e.academy_id = a.id 
      WHERE e.id = event_attendance.event_id AND (a.admin_user_id = auth.uid() OR EXISTS (SELECT 1 FROM academy_staff WHERE academy_id = a.id AND user_id = auth.uid()))
    )
  );

CREATE POLICY "Athletes can manage own attendance" ON public.event_attendance
  FOR ALL USING (athlete_id = auth.uid());

-- RLS Policies for player_evaluations
CREATE POLICY "Coaches can manage evaluations" ON public.player_evaluations
  FOR ALL USING (evaluator_id = auth.uid() OR 
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
  );

CREATE POLICY "Athletes can view their evaluations" ON public.player_evaluations
  FOR SELECT USING (athlete_id = auth.uid() AND is_visible_to_player = true);

-- RLS Policies for training_sessions
CREATE POLICY "Coaches can manage sessions" ON public.training_sessions
  FOR ALL USING (
    coach_id = auth.uid() OR
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
  );

CREATE POLICY "Public sessions viewable by all" ON public.training_sessions
  FOR SELECT USING (is_public = true);

-- RLS Policies for drill_library
CREATE POLICY "Coaches can manage drills" ON public.drill_library
  FOR ALL USING (
    coach_id = auth.uid() OR
    (academy_id IS NOT NULL AND EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid()))
  );

CREATE POLICY "Public drills viewable by all" ON public.drill_library
  FOR SELECT USING (is_public = true);

-- RLS Policies for academy_messages
CREATE POLICY "Academy members can view messages" ON public.academy_messages
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
    OR EXISTS (SELECT 1 FROM academy_staff WHERE academy_id = academy_messages.academy_id AND user_id = auth.uid())
    OR EXISTS (SELECT 1 FROM academy_athletes WHERE academy_id = academy_messages.academy_id AND athlete_id = auth.uid())
  );

CREATE POLICY "Staff can send messages" ON public.academy_messages
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
    OR EXISTS (SELECT 1 FROM academy_staff WHERE academy_id = academy_messages.academy_id AND user_id = auth.uid())
  );

-- RLS Policies for academy_invoices
CREATE POLICY "Academy admins can manage invoices" ON public.academy_invoices
  FOR ALL USING (
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
  );

CREATE POLICY "Athletes/parents can view their invoices" ON public.academy_invoices
  FOR SELECT USING (athlete_id = auth.uid() OR parent_id = auth.uid());

-- RLS Policies for academy_tryouts
CREATE POLICY "Academy admins can manage tryouts" ON public.academy_tryouts
  FOR ALL USING (
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
  );

CREATE POLICY "Everyone can view tryouts" ON public.academy_tryouts
  FOR SELECT USING (true);

-- RLS Policies for tryout_registrations
CREATE POLICY "Staff can view all registrations" ON public.tryout_registrations
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM academy_tryouts t 
      JOIN academies a ON t.academy_id = a.id 
      WHERE t.id = tryout_registrations.tryout_id AND a.admin_user_id = auth.uid()
    )
  );

CREATE POLICY "Anyone can register" ON public.tryout_registrations
  FOR INSERT WITH CHECK (true);

CREATE POLICY "Registrants can view own registration" ON public.tryout_registrations
  FOR SELECT USING (athlete_id = auth.uid());

-- RLS Policies for academy_staff
CREATE POLICY "Academy admins can manage staff" ON public.academy_staff
  FOR ALL USING (
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
  );

CREATE POLICY "Staff can view colleagues" ON public.academy_staff
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM academy_staff s WHERE s.academy_id = academy_staff.academy_id AND s.user_id = auth.uid())
  );

-- RLS Policies for academy_public_profiles
CREATE POLICY "Admins can manage public profile" ON public.academy_public_profiles
  FOR ALL USING (
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
  );

CREATE POLICY "Published profiles are public" ON public.academy_public_profiles
  FOR SELECT USING (is_published = true);

-- RLS Policies for academy_media
CREATE POLICY "Staff can manage media" ON public.academy_media
  FOR ALL USING (
    uploaded_by = auth.uid() OR
    EXISTS (SELECT 1 FROM academies WHERE id = academy_id AND admin_user_id = auth.uid())
  );

CREATE POLICY "Public media viewable by all" ON public.academy_media
  FOR SELECT USING (is_public = true);

-- RLS for group chats
CREATE POLICY "Members can view group chats" ON public.academy_group_chats
  FOR SELECT USING (auth.uid() = ANY(members));

CREATE POLICY "Admins can manage group chats" ON public.academy_group_chats
  FOR ALL USING (auth.uid() = ANY(admins));

CREATE POLICY "Members can view messages" ON public.group_chat_messages
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM academy_group_chats WHERE id = chat_id AND auth.uid() = ANY(members))
  );

CREATE POLICY "Members can send messages" ON public.group_chat_messages
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM academy_group_chats WHERE id = chat_id AND auth.uid() = ANY(members))
  );

-- Enable realtime for key tables
ALTER PUBLICATION supabase_realtime ADD TABLE public.academy_messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.group_chat_messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.event_attendance;
