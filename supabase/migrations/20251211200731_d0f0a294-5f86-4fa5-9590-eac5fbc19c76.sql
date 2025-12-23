-- Parent document vault storage
CREATE TABLE public.parent_documents (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_user_id uuid NOT NULL,
  athlete_user_id uuid,
  document_type text NOT NULL,
  file_name text NOT NULL,
  file_url text NOT NULL,
  file_size integer,
  notes text,
  uploaded_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.parent_documents ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Parents can manage own documents"
ON public.parent_documents FOR ALL
USING (auth.uid() = parent_user_id)
WITH CHECK (auth.uid() = parent_user_id);

CREATE POLICY "Athletes can view documents about them"
ON public.parent_documents FOR SELECT
USING (auth.uid() = athlete_user_id);

-- Parent college suggestions (shared list feature)
CREATE TABLE public.parent_college_suggestions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_user_id uuid NOT NULL,
  athlete_user_id uuid NOT NULL,
  university_id uuid NOT NULL REFERENCES public.universities(id),
  status text DEFAULT 'pending',
  parent_notes text,
  athlete_response text,
  created_at timestamp with time zone DEFAULT now(),
  responded_at timestamp with time zone
);

ALTER TABLE public.parent_college_suggestions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Parents can manage own suggestions"
ON public.parent_college_suggestions FOR ALL
USING (auth.uid() = parent_user_id)
WITH CHECK (auth.uid() = parent_user_id);

CREATE POLICY "Athletes can view and respond to suggestions"
ON public.parent_college_suggestions FOR ALL
USING (auth.uid() = athlete_user_id)
WITH CHECK (auth.uid() = athlete_user_id);

-- Recruiting progress tracking
CREATE TABLE public.recruiting_progress (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  athlete_user_id uuid NOT NULL UNIQUE,
  profile_completed boolean DEFAULT false,
  profile_completed_at timestamp with time zone,
  highlight_uploaded boolean DEFAULT false,
  highlight_uploaded_at timestamp with time zone,
  transcript_added boolean DEFAULT false,
  transcript_added_at timestamp with time zone,
  colleges_selected boolean DEFAULT false,
  colleges_selected_at timestamp with time zone,
  outreach_started boolean DEFAULT false,
  outreach_started_at timestamp with time zone,
  coach_responses boolean DEFAULT false,
  coach_responses_at timestamp with time zone,
  evaluations_received boolean DEFAULT false,
  evaluations_received_at timestamp with time zone,
  offers_received boolean DEFAULT false,
  offers_received_at timestamp with time zone,
  committed boolean DEFAULT false,
  committed_at timestamp with time zone,
  staff_notes jsonb DEFAULT '[]'::jsonb,
  updated_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.recruiting_progress ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Athletes can manage own progress"
ON public.recruiting_progress FOR ALL
USING (auth.uid() = athlete_user_id)
WITH CHECK (auth.uid() = athlete_user_id);

CREATE POLICY "Parents can view linked athlete progress"
ON public.recruiting_progress FOR SELECT
USING (EXISTS (
  SELECT 1 FROM parent_profiles pp 
  WHERE pp.user_id = auth.uid() 
  AND pp.linked_athlete_id = recruiting_progress.athlete_user_id
));

-- Parent notifications
CREATE TABLE public.parent_notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_user_id uuid NOT NULL,
  athlete_user_id uuid,
  notification_type text NOT NULL,
  title text NOT NULL,
  description text,
  reference_id uuid,
  is_read boolean DEFAULT false,
  created_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.parent_notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Parents can manage own notifications"
ON public.parent_notifications FOR ALL
USING (auth.uid() = parent_user_id)
WITH CHECK (auth.uid() = parent_user_id);

-- Scholarship estimates for financial planning
CREATE TABLE public.scholarship_estimates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  athlete_user_id uuid NOT NULL,
  university_id uuid REFERENCES public.universities(id),
  division text,
  athletic_scholarship_percent numeric DEFAULT 0,
  academic_scholarship_percent numeric DEFAULT 0,
  need_based_aid_percent numeric DEFAULT 0,
  estimated_cost_after_aid integer,
  notes text,
  calculated_at timestamp with time zone DEFAULT now()
);

ALTER TABLE public.scholarship_estimates ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Athletes can manage own estimates"
ON public.scholarship_estimates FOR ALL
USING (auth.uid() = athlete_user_id)
WITH CHECK (auth.uid() = athlete_user_id);

CREATE POLICY "Parents can view linked athlete estimates"
ON public.scholarship_estimates FOR SELECT
USING (EXISTS (
  SELECT 1 FROM parent_profiles pp 
  WHERE pp.user_id = auth.uid() 
  AND pp.linked_athlete_id = scholarship_estimates.athlete_user_id
));

-- Create storage bucket for parent documents
INSERT INTO storage.buckets (id, name, public) VALUES ('parent-documents', 'parent-documents', false)
ON CONFLICT (id) DO NOTHING;

-- Storage policies for parent documents
CREATE POLICY "Parents can upload documents"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'parent-documents' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "Parents can view own documents"
ON storage.objects FOR SELECT
USING (bucket_id = 'parent-documents' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "Parents can delete own documents"
ON storage.objects FOR DELETE
USING (bucket_id = 'parent-documents' AND auth.uid()::text = (storage.foldername(name))[1]);