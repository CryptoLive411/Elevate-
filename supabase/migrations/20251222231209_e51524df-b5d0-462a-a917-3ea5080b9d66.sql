-- Create storage bucket for reel drafts
INSERT INTO storage.buckets (id, name, public)
VALUES ('reel-drafts', 'reel-drafts', false)
ON CONFLICT (id) DO NOTHING;

-- Allow users to upload their own draft videos
CREATE POLICY "Users can upload draft videos"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'reel-drafts' AND auth.uid()::text = (storage.foldername(name))[1]);

-- Allow users to view their own draft videos
CREATE POLICY "Users can view their own draft videos"
ON storage.objects FOR SELECT
USING (bucket_id = 'reel-drafts' AND auth.uid()::text = (storage.foldername(name))[1]);

-- Allow users to delete their own draft videos
CREATE POLICY "Users can delete their own draft videos"
ON storage.objects FOR DELETE
USING (bucket_id = 'reel-drafts' AND auth.uid()::text = (storage.foldername(name))[1]);

-- Add video_urls column to reel_drafts to store storage paths
ALTER TABLE public.reel_drafts 
ADD COLUMN IF NOT EXISTS video_urls text[] DEFAULT '{}';

-- Add thumbnail_url for preview
ALTER TABLE public.reel_drafts
ADD COLUMN IF NOT EXISTS thumbnail_url text;