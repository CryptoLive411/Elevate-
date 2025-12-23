-- Add archive, pin, and request status to threads
ALTER TABLE public.threads 
ADD COLUMN IF NOT EXISTS is_archived_by_a boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS is_archived_by_b boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS is_pinned_by_a boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS is_pinned_by_b boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS request_status text DEFAULT 'accepted';

-- Add policy for users to update their own thread settings
CREATE POLICY "Users can update own thread settings"
ON public.threads
FOR UPDATE
USING ((auth.uid() = user_a_id) OR (auth.uid() = user_b_id))
WITH CHECK ((auth.uid() = user_a_id) OR (auth.uid() = user_b_id));

-- Create message_attachments table for file uploads
CREATE TABLE IF NOT EXISTS public.message_attachments (
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  message_id uuid NOT NULL REFERENCES public.messages(id) ON DELETE CASCADE,
  file_url text NOT NULL,
  file_name text NOT NULL,
  file_type text NOT NULL,
  file_size integer,
  created_at timestamp with time zone DEFAULT now()
);

-- Enable RLS on attachments
ALTER TABLE public.message_attachments ENABLE ROW LEVEL SECURITY;

-- Attachments viewable by thread participants
CREATE POLICY "Thread participants can view attachments"
ON public.message_attachments
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM public.messages m
    JOIN public.threads t ON t.id = m.thread_id
    WHERE m.id = message_attachments.message_id
    AND (t.user_a_id = auth.uid() OR t.user_b_id = auth.uid())
  )
);

-- Users can insert attachments for their messages
CREATE POLICY "Users can insert attachments for own messages"
ON public.message_attachments
FOR INSERT
WITH CHECK (
  EXISTS (
    SELECT 1 FROM public.messages m
    WHERE m.id = message_attachments.message_id
    AND m.sender_id = auth.uid()
  )
);

-- Create storage bucket for message attachments if not exists
INSERT INTO storage.buckets (id, name, public)
VALUES ('message-attachments', 'message-attachments', true)
ON CONFLICT (id) DO NOTHING;

-- Storage policies for message attachments
CREATE POLICY "Authenticated users can upload message attachments"
ON storage.objects
FOR INSERT
WITH CHECK (bucket_id = 'message-attachments' AND auth.role() = 'authenticated');

CREATE POLICY "Message attachments are publicly accessible"
ON storage.objects
FOR SELECT
USING (bucket_id = 'message-attachments');