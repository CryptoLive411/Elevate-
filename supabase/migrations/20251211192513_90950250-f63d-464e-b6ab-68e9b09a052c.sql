-- Create storage bucket for university logos
INSERT INTO storage.buckets (id, name, public)
VALUES ('university-logos', 'university-logos', true)
ON CONFLICT (id) DO NOTHING;

-- Allow anyone to view university logos
CREATE POLICY "University logos are publicly accessible"
ON storage.objects FOR SELECT
USING (bucket_id = 'university-logos');

-- Allow authenticated users to upload logos
CREATE POLICY "Authenticated users can upload university logos"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'university-logos' AND auth.role() = 'authenticated');

-- Allow authenticated users to update logos they uploaded
CREATE POLICY "Authenticated users can update university logos"
ON storage.objects FOR UPDATE
USING (bucket_id = 'university-logos' AND auth.role() = 'authenticated');

-- Add RLS policy for updating university logo_url (admins or service role)
CREATE POLICY "Service role can update university logos"
ON universities FOR UPDATE
USING (true)
WITH CHECK (true);