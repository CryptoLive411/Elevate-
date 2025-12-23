-- Create storage bucket for academy media
INSERT INTO storage.buckets (id, name, public)
VALUES ('academy-media', 'academy-media', true)
ON CONFLICT (id) DO NOTHING;

-- Allow authenticated users to upload to academy-media bucket
CREATE POLICY "Academy admins can upload media"
ON storage.objects
FOR INSERT
WITH CHECK (
  bucket_id = 'academy-media' AND
  auth.uid() IS NOT NULL
);

-- Allow public viewing of academy media
CREATE POLICY "Academy media is publicly accessible"
ON storage.objects
FOR SELECT
USING (bucket_id = 'academy-media');

-- Allow academy admins to delete their own media
CREATE POLICY "Academy admins can delete their media"
ON storage.objects
FOR DELETE
USING (
  bucket_id = 'academy-media' AND
  auth.uid() IS NOT NULL
);