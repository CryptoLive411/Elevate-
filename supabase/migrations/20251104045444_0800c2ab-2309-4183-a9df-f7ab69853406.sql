-- Add more profile fields for detailed athlete info
ALTER TABLE public.profiles
ADD COLUMN sport text,
ADD COLUMN height_inches int,
ADD COLUMN weight_lbs int,
ADD COLUMN dominant_hand text,
ADD COLUMN achievements text[],
ADD COLUMN video_urls text[],
ADD COLUMN city text,
ADD COLUMN state text,
ADD COLUMN zip_code text,
ADD COLUMN phone text,
ADD COLUMN parent_email text,
ADD COLUMN high_school text,
ADD COLUMN club_team text,
ADD COLUMN years_experience int,
ADD COLUMN profile_completed boolean default false;

-- Showcases/Events table
CREATE TABLE public.showcases (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  sport text not null,
  location text not null,
  city text not null,
  state text not null,
  venue text,
  start_date timestamptz not null,
  end_date timestamptz not null,
  registration_deadline timestamptz,
  max_participants int,
  current_participants int default 0,
  price_cents int default 0,
  organizer_id uuid references public.profiles(id) on delete set null,
  image_url text,
  requirements text[],
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

ALTER TABLE public.showcases enable row level security;

CREATE POLICY "Showcases viewable by everyone"
  ON public.showcases FOR SELECT
  USING (true);

CREATE POLICY "Organizers can manage showcases"
  ON public.showcases FOR ALL
  USING (auth.uid() = organizer_id)
  WITH CHECK (auth.uid() = organizer_id);

-- Showcase registrations
CREATE TABLE public.showcase_registrations (
  id uuid primary key default gen_random_uuid(),
  showcase_id uuid references public.showcases(id) on delete cascade not null,
  user_id uuid references public.profiles(id) on delete cascade not null,
  status text check (status in ('pending', 'confirmed', 'cancelled', 'attended')) default 'pending',
  notes text,
  registered_at timestamptz default now(),
  unique (showcase_id, user_id)
);

ALTER TABLE public.showcase_registrations enable row level security;

CREATE POLICY "Users can view own registrations"
  ON public.showcase_registrations FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can create registrations"
  ON public.showcase_registrations FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own registrations"
  ON public.showcase_registrations FOR UPDATE
  USING (auth.uid() = user_id);

-- Universities table
CREATE TABLE public.universities (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  location text not null,
  division text,
  conference text,
  sports text[],
  description text,
  logo_url text,
  website_url text,
  avg_gpa numeric(3,2),
  tuition_cents bigint,
  created_at timestamptz default now()
);

ALTER TABLE public.universities enable row level security;

CREATE POLICY "Universities viewable by everyone"
  ON public.universities FOR SELECT
  USING (true);

-- User university recommendations
CREATE TABLE public.university_recommendations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete cascade not null,
  university_id uuid references public.universities(id) on delete cascade not null,
  match_score int check (match_score >= 0 and match_score <= 100),
  reasons text[],
  created_at timestamptz default now(),
  unique (user_id, university_id)
);

ALTER TABLE public.university_recommendations enable row level security;

CREATE POLICY "Users can view own recommendations"
  ON public.university_recommendations FOR SELECT
  USING (auth.uid() = user_id);

-- User interests/saved universities
CREATE TABLE public.saved_universities (
  user_id uuid references public.profiles(id) on delete cascade not null,
  university_id uuid references public.universities(id) on delete cascade not null,
  notes text,
  created_at timestamptz default now(),
  primary key (user_id, university_id)
);

ALTER TABLE public.saved_universities enable row level security;

CREATE POLICY "Users can manage own saved universities"
  ON public.saved_universities FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Enable realtime for showcases
ALTER PUBLICATION supabase_realtime ADD TABLE public.showcases;
ALTER PUBLICATION supabase_realtime ADD TABLE public.showcase_registrations;