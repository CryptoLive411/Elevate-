-- Mentor Orders (for coach marketplace)
CREATE TABLE public.mentor_orders (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  service_id UUID NOT NULL REFERENCES public.mentor_services(id) ON DELETE CASCADE,
  athlete_user_id UUID NOT NULL,
  parent_user_id UUID,
  coach_user_id UUID NOT NULL,
  amount_gross INTEGER NOT NULL DEFAULT 0,
  platform_fee INTEGER NOT NULL DEFAULT 0,
  amount_net INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'paid', 'in_progress', 'delivered', 'completed', 'refunded', 'disputed')),
  due_date TIMESTAMP WITH TIME ZONE,
  requirements_submitted JSONB DEFAULT '{}'::jsonb,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Mentor Order Messages
CREATE TABLE public.mentor_order_messages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  order_id UUID NOT NULL REFERENCES public.mentor_orders(id) ON DELETE CASCADE,
  sender_user_id UUID NOT NULL,
  body TEXT NOT NULL,
  attachments TEXT[] DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Coach Showcases (separate from general showcases table)
CREATE TABLE public.coach_showcases (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  host_coach_user_id UUID NOT NULL,
  sport TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  location TEXT,
  location_address TEXT,
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE,
  capacity INTEGER,
  pricing_schema JSONB DEFAULT '{"type": "free", "price": 0}'::jsonb,
  eligibility_filters JSONB DEFAULT '{}'::jsonb,
  registration_form_schema JSONB DEFAULT '[]'::jsonb,
  is_invite_only BOOLEAN DEFAULT false,
  is_public BOOLEAN DEFAULT true,
  status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'completed', 'cancelled')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Showcase Registrations
CREATE TABLE public.coach_showcase_registrations (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  showcase_id UUID NOT NULL REFERENCES public.coach_showcases(id) ON DELETE CASCADE,
  athlete_user_id UUID NOT NULL,
  parent_user_id UUID,
  ticket_type TEXT DEFAULT 'standard',
  payment_status TEXT DEFAULT 'free' CHECK (payment_status IN ('free', 'pending', 'paid', 'refunded')),
  payment_amount INTEGER DEFAULT 0,
  registration_data JSONB DEFAULT '{}'::jsonb,
  checked_in BOOLEAN DEFAULT false,
  check_in_time TIMESTAMP WITH TIME ZONE,
  status TEXT DEFAULT 'registered' CHECK (status IN ('registered', 'confirmed', 'cancelled', 'no_show')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Showcase Evaluations
CREATE TABLE public.coach_showcase_evaluations (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  showcase_id UUID NOT NULL REFERENCES public.coach_showcases(id) ON DELETE CASCADE,
  coach_user_id UUID NOT NULL,
  athlete_user_id UUID NOT NULL,
  rubric_scores JSONB DEFAULT '{}'::jsonb,
  notes TEXT,
  tags TEXT[] DEFAULT '{}',
  is_shortlisted BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Unified Transactions
CREATE TABLE public.coach_transactions (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  coach_user_id UUID NOT NULL,
  source_type TEXT NOT NULL CHECK (source_type IN ('mentor_order', 'showcase_registration', 'other')),
  source_id UUID,
  gross_amount INTEGER NOT NULL DEFAULT 0,
  platform_fee INTEGER NOT NULL DEFAULT 0,
  net_amount INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'available', 'paid', 'refunded')),
  description TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Payout Accounts
CREATE TABLE public.coach_payout_accounts (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  coach_user_id UUID NOT NULL UNIQUE,
  provider TEXT NOT NULL DEFAULT 'stripe',
  provider_account_id TEXT,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'active', 'suspended')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Indexes
CREATE INDEX idx_mentor_orders_service ON public.mentor_orders(service_id);
CREATE INDEX idx_mentor_orders_athlete ON public.mentor_orders(athlete_user_id);
CREATE INDEX idx_mentor_orders_coach ON public.mentor_orders(coach_user_id);
CREATE INDEX idx_coach_showcases_host ON public.coach_showcases(host_coach_user_id);
CREATE INDEX idx_coach_showcase_registrations_showcase ON public.coach_showcase_registrations(showcase_id);
CREATE INDEX idx_coach_transactions_coach ON public.coach_transactions(coach_user_id);

-- Enable RLS
ALTER TABLE public.mentor_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentor_order_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coach_showcases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coach_showcase_registrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coach_showcase_evaluations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coach_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coach_payout_accounts ENABLE ROW LEVEL SECURITY;

-- RLS Policies for mentor_orders
CREATE POLICY "Coaches can view their orders" ON public.mentor_orders
  FOR SELECT USING (coach_user_id = auth.uid());
CREATE POLICY "Athletes can view their own orders" ON public.mentor_orders
  FOR SELECT USING (athlete_user_id = auth.uid());
CREATE POLICY "Athletes can create orders" ON public.mentor_orders
  FOR INSERT WITH CHECK (athlete_user_id = auth.uid());
CREATE POLICY "Coaches can update their orders" ON public.mentor_orders
  FOR UPDATE USING (coach_user_id = auth.uid());

-- RLS Policies for mentor_order_messages
CREATE POLICY "Order participants can view messages" ON public.mentor_order_messages
  FOR SELECT USING (
    order_id IN (
      SELECT id FROM public.mentor_orders 
      WHERE athlete_user_id = auth.uid() OR coach_user_id = auth.uid()
    )
  );
CREATE POLICY "Order participants can send messages" ON public.mentor_order_messages
  FOR INSERT WITH CHECK (sender_user_id = auth.uid());

-- RLS Policies for coach_showcases
CREATE POLICY "Coaches can manage their own showcases" ON public.coach_showcases
  FOR ALL USING (host_coach_user_id = auth.uid());
CREATE POLICY "Anyone can view published showcases" ON public.coach_showcases
  FOR SELECT USING (status = 'published' AND is_public = true);

-- RLS Policies for coach_showcase_registrations
CREATE POLICY "Coaches can view registrations for their showcases" ON public.coach_showcase_registrations
  FOR SELECT USING (
    showcase_id IN (SELECT id FROM public.coach_showcases WHERE host_coach_user_id = auth.uid())
  );
CREATE POLICY "Athletes can view their own registrations" ON public.coach_showcase_registrations
  FOR SELECT USING (athlete_user_id = auth.uid());
CREATE POLICY "Athletes can register" ON public.coach_showcase_registrations
  FOR INSERT WITH CHECK (athlete_user_id = auth.uid());
CREATE POLICY "Coaches can update registrations" ON public.coach_showcase_registrations
  FOR UPDATE USING (
    showcase_id IN (SELECT id FROM public.coach_showcases WHERE host_coach_user_id = auth.uid())
  );

-- RLS Policies for coach_showcase_evaluations
CREATE POLICY "Coaches can manage evaluations for their showcases" ON public.coach_showcase_evaluations
  FOR ALL USING (coach_user_id = auth.uid());
CREATE POLICY "Athletes can view their own evaluations" ON public.coach_showcase_evaluations
  FOR SELECT USING (athlete_user_id = auth.uid());

-- RLS Policies for coach_transactions
CREATE POLICY "Coaches can view their own transactions" ON public.coach_transactions
  FOR SELECT USING (coach_user_id = auth.uid());

-- RLS Policies for coach_payout_accounts
CREATE POLICY "Coaches can manage their own payout account" ON public.coach_payout_accounts
  FOR ALL USING (coach_user_id = auth.uid());