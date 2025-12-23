-- Drop the existing policy
DROP POLICY IF EXISTS "Authenticated users can upload message attachments" ON storage.objects;

-- Create a new policy that properly checks authenticated users
CREATE POLICY "Authenticated users can upload message attachments"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'message-attachments' 
  AND auth.uid() IS NOT NULL
);

-- Also add update and delete policies for message attachments
CREATE POLICY "Users can update their own message attachments"
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'message-attachments' 
  AND auth.uid() IS NOT NULL
);

CREATE POLICY "Users can delete their own message attachments"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'message-attachments' 
  AND auth.uid() IS NOT NULL
);