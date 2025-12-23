-- Add RLS policy for mentors to update booking status
CREATE POLICY "Mentors can update their bookings"
ON public.bookings
FOR UPDATE
USING (auth.uid() = mentor_id)
WITH CHECK (auth.uid() = mentor_id);