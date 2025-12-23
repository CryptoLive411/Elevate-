-- Create storage bucket for post media (videos, images, highlights)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'post-media',
  'post-media',
  true,
  104857600, -- 100MB limit
  ARRAY['video/mp4', 'video/quicktime', 'video/x-msvideo', 'image/jpeg', 'image/png', 'image/gif', 'image/webp']
);

-- RLS policies for post-media bucket
CREATE POLICY "Users can upload their own media"
ON storage.objects
FOR INSERT
WITH CHECK (
  bucket_id = 'post-media' AND
  auth.uid()::text = (storage.foldername(name))[1]
);

CREATE POLICY "Media is publicly accessible"
ON storage.objects
FOR SELECT
USING (bucket_id = 'post-media');

CREATE POLICY "Users can update their own media"
ON storage.objects
FOR UPDATE
USING (
  bucket_id = 'post-media' AND
  auth.uid()::text = (storage.foldername(name))[1]
);

CREATE POLICY "Users can delete their own media"
ON storage.objects
FOR DELETE
USING (
  bucket_id = 'post-media' AND
  auth.uid()::text = (storage.foldername(name))[1]
);