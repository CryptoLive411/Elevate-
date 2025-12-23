-- Add public resume settings to profiles
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS public_resume_enabled boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS public_resume_slug text UNIQUE,
ADD COLUMN IF NOT EXISTS resume_visibility jsonb DEFAULT '{"show_gpa": true, "show_video": true, "show_contact": false, "show_stats": true}'::jsonb;

-- Create index for public resume lookups
CREATE INDEX IF NOT EXISTS idx_profiles_resume_slug ON public.profiles(public_resume_slug) WHERE public_resume_slug IS NOT NULL;

-- Add deadline alerts table
CREATE TABLE IF NOT EXISTS public.deadline_alerts (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid NOT NULL,
  alert_type text NOT NULL, -- 'showcase', 'scholarship', 'message_reminder', 'profile_incomplete'
  reference_id uuid, -- showcase_id, university_id, thread_id, etc.
  title text NOT NULL,
  description text,
  deadline_at timestamp with time zone,
  is_read boolean DEFAULT false,
  created_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.deadline_alerts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own alerts"
ON public.deadline_alerts FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can manage own alerts"
ON public.deadline_alerts FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- Add message templates table
CREATE TABLE IF NOT EXISTS public.message_templates (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid,
  category text NOT NULL, -- 'initial_outreach', 'follow_up', 'thank_you', 'inquiry'
  title text NOT NULL,
  content text NOT NULL,
  is_system boolean DEFAULT false,
  created_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.message_templates ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can view system templates"
ON public.message_templates FOR SELECT
USING (is_system = true OR auth.uid() = user_id);

CREATE POLICY "Users can manage own templates"
ON public.message_templates FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- Insert default system message templates
INSERT INTO public.message_templates (category, title, content, is_system) VALUES
('initial_outreach', 'Introduction to Coach', 'Dear Coach [Name],

My name is [Your Name], and I am a [Position] from [High School/Club]. I am reaching out because I am very interested in your [Sport] program at [University].

I am currently a [Grade] with a [GPA] GPA, and I will be graduating in [Year]. I believe my skills and academic dedication would be a great fit for your program.

I would love the opportunity to learn more about your program and discuss how I might contribute to your team.

Thank you for your time and consideration.

Best regards,
[Your Name]', true),
('follow_up', 'Follow-Up Message', 'Dear Coach [Name],

I wanted to follow up on my previous message regarding my interest in your [Sport] program. I remain very enthusiastic about the opportunity to be part of [University].

Since my last message, I have [mention any recent achievements, games, or showcases]. I would welcome the chance to discuss my qualifications further.

Thank you again for your consideration.

Best regards,
[Your Name]', true),
('thank_you', 'Thank You Note', 'Dear Coach [Name],

Thank you so much for taking the time to [speak with me/respond to my email/meet with me]. I truly appreciate learning more about [University] and your [Sport] program.

Our conversation reinforced my interest in becoming part of your team. I am excited about the possibility of contributing to [University].

Thank you again for your time and consideration.

Best regards,
[Your Name]', true),
('inquiry', 'Showcase Inquiry', 'Dear Coach [Name],

I am writing to express my interest in attending the upcoming [Showcase Name] on [Date]. I am a [Position] looking to showcase my abilities for college coaches.

I would like to know if you will be attending this event, as I would love the opportunity to meet you and demonstrate my skills.

Thank you for your time.

Best regards,
[Your Name]', true);