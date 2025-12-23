-- Add language and region fields to profiles table
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS preferred_language TEXT DEFAULT 'en',
ADD COLUMN IF NOT EXISTS country TEXT,
ADD COLUMN IF NOT EXISTS region TEXT,
ADD COLUMN IF NOT EXISTS latitude NUMERIC,
ADD COLUMN IF NOT EXISTS longitude NUMERIC;

-- Create supported_sports table for multi-sport support
CREATE TABLE IF NOT EXISTS public.supported_sports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  icon TEXT,
  is_active BOOLEAN DEFAULT true,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.supported_sports ENABLE ROW LEVEL SECURITY;

-- Public read access for sports
CREATE POLICY "Sports viewable by everyone" ON public.supported_sports
  FOR SELECT USING (true);

-- Insert major sports
INSERT INTO public.supported_sports (name, icon, display_order) VALUES
  ('Soccer', '⚽', 1),
  ('Basketball', '🏀', 2),
  ('Football', '🏈', 3),
  ('Baseball', '⚾', 4),
  ('Volleyball', '🏐', 5),
  ('Tennis', '🎾', 6),
  ('Swimming', '🏊', 7),
  ('Track & Field', '🏃', 8),
  ('Golf', '⛳', 9),
  ('Lacrosse', '🥍', 10),
  ('Hockey', '🏒', 11),
  ('Softball', '🥎', 12),
  ('Wrestling', '🤼', 13),
  ('Gymnastics', '🤸', 14),
  ('Cross Country', '🏃‍♂️', 15),
  ('Field Hockey', '🏑', 16),
  ('Water Polo', '🤽', 17),
  ('Rowing', '🚣', 18),
  ('Rugby', '🏉', 19),
  ('Cricket', '🏏', 20)
ON CONFLICT (name) DO NOTHING;

-- Create user_languages table for tracking preferred languages
CREATE TABLE IF NOT EXISTS public.supported_languages (
  code TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  native_name TEXT NOT NULL,
  is_active BOOLEAN DEFAULT true,
  display_order INTEGER DEFAULT 0
);

ALTER TABLE public.supported_languages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Languages viewable by everyone" ON public.supported_languages
  FOR SELECT USING (true);

-- Insert common languages
INSERT INTO public.supported_languages (code, name, native_name, display_order) VALUES
  ('en', 'English', 'English', 1),
  ('es', 'Spanish', 'Español', 2),
  ('pt', 'Portuguese', 'Português', 3),
  ('fr', 'French', 'Français', 4),
  ('de', 'German', 'Deutsch', 5),
  ('it', 'Italian', 'Italiano', 6),
  ('nl', 'Dutch', 'Nederlands', 7),
  ('ar', 'Arabic', 'العربية', 8),
  ('zh', 'Chinese', '中文', 9),
  ('ja', 'Japanese', '日本語', 10),
  ('ko', 'Korean', '한국어', 11),
  ('hi', 'Hindi', 'हिन्दी', 12),
  ('ru', 'Russian', 'Русский', 13),
  ('tr', 'Turkish', 'Türkçe', 14),
  ('pl', 'Polish', 'Polski', 15),
  ('sv', 'Swedish', 'Svenska', 16),
  ('da', 'Danish', 'Dansk', 17),
  ('no', 'Norwegian', 'Norsk', 18),
  ('fi', 'Finnish', 'Suomi', 19),
  ('el', 'Greek', 'Ελληνικά', 20)
ON CONFLICT (code) DO NOTHING;